-- OUR-169 abuse detection, internal reporter reputation and trust metrics
-- (phases F7 and F8). Apply after 2026-11-30_business_report_moderation.sql.
--
-- * Vote rings: after a counted `yes` confirmation the owner's listings are
--   checked. A listing with at least `ring_min_confirmations` counted `yes`
--   answers is paused (`verification_paused`, mark removed) and queued for
--   moderation when at least `velocity_limit` % of them
--     - `burst`: arrived inside `velocity_window`, or
--     - `same_period`: come from accounts created inside `ring_same_period`, or
--     - `owner_group`: come from accounts (at least `ring_shared_accounts`)
--       that also confirmed another listing of the same owner.
--   Only answers newer than the last resolved flag are considered.
--   Flags live in `business_abuse_flags`; the pause is logged as `system`.
-- * `resolve_abuse_flag(flag, release)` (reviewers, not their own business)
--   releases or keeps the pause and logs the decision.
-- * Reputation: a reporter whose reports were dismissed at least
--   `reporter_discard_limit` times and never upheld stops counting for the
--   automatic hiding threshold. Never exposed to clients.
-- * `get_trust_metrics()` (reviewers, read only): the metrics of the plan.
begin;

alter table private.trust_settings
  add column if not exists ring_min_confirmations integer not null default 5 check (ring_min_confirmations > 0),
  add column if not exists ring_same_period interval not null default interval '24 hours',
  add column if not exists ring_shared_accounts integer not null default 3 check (ring_shared_accounts > 0),
  add column if not exists reporter_discard_limit integer not null default 3 check (reporter_discard_limit > 0);

create table if not exists public.business_abuse_flags (
  id bigint generated always as identity primary key,
  business_id uuid not null references public.businesses(business_id) on delete cascade,
  signal text not null check (signal in ('burst', 'same_period', 'owner_group')),
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by uuid references auth.users(id) on delete set null,
  resolution text check (resolution in ('released', 'kept')),
  constraint business_abuse_flags_resolved_together
    check ((resolved_at is null) = (resolution is null))
);
create unique index if not exists business_abuse_flags_one_open_idx
  on public.business_abuse_flags (business_id) where resolved_at is null;
alter table public.business_abuse_flags enable row level security;
revoke all on public.business_abuse_flags from public, anon, authenticated;
grant select on public.business_abuse_flags to authenticated;
drop policy if exists business_abuse_flags_select_reviewer on public.business_abuse_flags;
create policy business_abuse_flags_select_reviewer
  on public.business_abuse_flags for select to authenticated
  using (public.is_reviewer());

create or replace function private.reporter_discounted(p_user uuid)
returns boolean language sql stable security definer
set search_path = pg_catalog, public, private
as $$
  select coalesce((
    select count(*) filter (where r.status = 'dismissed') >= cfg.reporter_discard_limit
       and count(*) filter (where r.status = 'upheld') = 0
      from public.business_reports r, private.trust_settings cfg
     where r.reporter_id = p_user and cfg.singleton
     group by cfg.reporter_discard_limit), false)
$$;
revoke all on function private.reporter_discounted(uuid) from public, anon, authenticated;

-- Reporters with a bad record no longer count towards the hiding threshold.
do $$
declare
  def text := pg_get_functiondef('private.evaluate_report_hiding(uuid)'::regprocedure);
  old_part text := E'and status = ''open'' and counted and created_at >= since\n      union';
  new_part text := E'and status = ''open'' and counted and created_at >= since\n         and not private.reporter_discounted(reporter_id)\n      union';
begin
  if position('reporter_discounted' in def) = 0 then
    if position(old_part in def) = 0 then raise exception 'hiding rule marker not found'; end if;
    execute replace(def, old_part, new_part);
  end if;
end $$;

create or replace function private.evaluate_vote_ring(p_business_id uuid)
returns boolean language plpgsql volatile security definer
set search_path = pg_catalog, public, private, auth
as $$
declare
  cfg private.trust_settings%rowtype;
  biz public.businesses%rowtype;
  since timestamptz;
  total integer;
  burst integer;
  same_period integer;
  shared integer;
  found_signal text;
begin
  select * into strict cfg from private.trust_settings where singleton;
  select * into biz from public.businesses where business_id = p_business_id for update;
  if not found or biz.status <> 'approved' or biz.verification_paused then return false; end if;
  since := coalesce((select max(resolved_at) from public.business_abuse_flags
                      where business_id = p_business_id), '-infinity'::timestamptz);

  with answers as (
    select c.user_id, c.created_at as answered_at, u.created_at as account_at
      from public.business_confirmations c join auth.users u on u.id = c.user_id
     where c.business_id = p_business_id and c.answer = 'yes' and c.counted
       and c.created_at > since
  ), windows as (
    select user_id,
           count(*) over (order by answered_at
             range between current row and cfg.velocity_window following) as burst_n,
           count(*) over (order by account_at
             range between current row and cfg.ring_same_period following) as period_n,
           exists (select 1 from public.business_confirmations c2
                    join public.businesses o on o.business_id = c2.business_id
                   where c2.user_id = answers.user_id and c2.answer = 'yes' and c2.counted
                     and o.owner_id = biz.owner_id and o.business_id <> p_business_id) as is_shared
      from answers
  )
  select count(*), max(burst_n), max(period_n), count(*) filter (where is_shared)
    into total, burst, same_period, shared from windows;
  if total < cfg.ring_min_confirmations then return false; end if;

  found_signal := case
    when burst * 100 >= cfg.velocity_limit * total then 'burst'
    when same_period * 100 >= cfg.velocity_limit * total then 'same_period'
    when shared >= cfg.ring_shared_accounts and shared * 100 >= cfg.velocity_limit * total then 'owner_group'
  end;
  if found_signal is null then return false; end if;

  update public.businesses set verification_paused = true, verified_at = null
   where business_id = p_business_id;
  insert into public.business_abuse_flags(business_id, signal) values (p_business_id, found_signal);
  insert into public.business_review_log(business_id, actor_id, actor_role, from_status, to_status, reason)
  values (p_business_id, null, 'system', biz.status, biz.status, 'verification_paused');
  return true;
end $$;
revoke all on function private.evaluate_vote_ring(uuid) from public, anon, authenticated;

create or replace function private.trigger_recompute_trust()
returns trigger language plpgsql security definer
set search_path = pg_catalog, public, private, auth
as $$
declare r record;
begin
  if tg_table_name = 'business_confirmations' then
    if new.answer = 'yes' and new.counted then
      -- The new answer may complete a ring on this listing or on a sibling.
      for r in select b.business_id from public.businesses b
                where b.owner_id = (select owner_id from public.businesses where business_id = new.business_id)
                  and b.status = 'approved'
      loop
        perform private.evaluate_vote_ring(r.business_id);
      end loop;
    end if;
  end if;
  perform private.recompute_business_trust(new.business_id);
  return null;
end $$;
revoke all on function private.trigger_recompute_trust() from public, anon, authenticated;

create or replace function public.resolve_abuse_flag(p_flag_id bigint, p_release boolean)
returns jsonb language plpgsql volatile security definer
set search_path = pg_catalog, public, private, auth
as $$
declare
  actor uuid := private.request_actor();
  flag public.business_abuse_flags%rowtype;
  biz public.businesses%rowtype;
begin
  if actor is null or not public.is_reviewer() then
    raise exception 'not_reviewer' using errcode = '42501';
  end if;
  select * into flag from public.business_abuse_flags where id = p_flag_id for update;
  if not found or flag.resolved_at is not null then
    raise exception 'case_not_open' using errcode = 'P0001';
  end if;
  select * into biz from public.businesses where business_id = flag.business_id for update;
  if biz.owner_id = actor then raise exception 'own_business' using errcode = '42501'; end if;

  update public.business_abuse_flags
     set resolved_at = now(), resolved_by = actor,
         resolution = case when p_release then 'released' else 'kept' end
   where id = p_flag_id;
  if p_release then
    update public.businesses set verification_paused = false where business_id = flag.business_id;
  end if;
  insert into public.business_review_log(business_id, actor_id, actor_role, from_status, to_status, reason)
  values (flag.business_id, actor, 'reviewer', biz.status, biz.status,
          case when p_release then 'pause_released' else 'pause_kept' end);
  if p_release then perform private.recompute_business_trust(flag.business_id); end if;
  return jsonb_build_object('flag_id', p_flag_id, 'released', p_release);
end $$;
revoke all on function public.resolve_abuse_flag(bigint, boolean) from public, anon;
grant execute on function public.resolve_abuse_flag(bigint, boolean) to authenticated;

-- The moderation list also carries open abuse flags.
create or replace function public.list_report_cases()
returns jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, private
as $$
declare actor uuid := private.request_actor();
begin
  if actor is null or not public.is_reviewer() then
    raise exception 'not_reviewer' using errcode = '42501';
  end if;
  return coalesce((select jsonb_agg(c order by (c->>'appeal_requested_at') is null,
                                    c->>'appeal_requested_at', c->>'first_report_at')
    from (
      select jsonb_build_object(
        'business_id', b.business_id, 'name', b.name, 'address', b.address, 'type', b.type,
        'status', b.status, 'appeal_requested_at', b.appeal_requested_at,
        'own_business', b.owner_id = actor,
        'reporters', (select count(distinct r.reporter_id) from public.business_reports r
                       where r.business_id = b.business_id and r.status = 'open'),
        'first_report_at', coalesce((select min(r.created_at) from public.business_reports r
                             where r.business_id = b.business_id and r.status = 'open'),
                             (select min(f.created_at) from public.business_abuse_flags f
                               where f.business_id = b.business_id and f.resolved_at is null)),
        'reasons', coalesce((select jsonb_agg(jsonb_build_object('reason', g.reason, 'count', g.total, 'notes', g.notes))
          from (select r.reason, count(*) total,
                       coalesce(jsonb_agg(r.note) filter (where r.note is not null), '[]'::jsonb) notes
                  from public.business_reports r
                 where r.business_id = b.business_id and r.status = 'open' group by r.reason) g), '[]'::jsonb),
        'flags', coalesce((select jsonb_agg(jsonb_build_object('id', f.id, 'signal', f.signal))
                   from public.business_abuse_flags f
                  where f.business_id = b.business_id and f.resolved_at is null), '[]'::jsonb)
      ) c
      from public.businesses b
      where b.status = 'under_review'
         or (b.status = 'approved' and (
              exists (select 1 from public.business_reports r where r.business_id = b.business_id and r.status = 'open')
              or exists (select 1 from public.business_abuse_flags f where f.business_id = b.business_id and f.resolved_at is null)))
    ) s), '[]'::jsonb);
end $$;
revoke all on function public.list_report_cases() from public, anon;
grant execute on function public.list_report_cases() to authenticated;

create or replace function public.get_trust_metrics()
returns jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, private
as $$
declare
  actor uuid := private.request_actor();
  active_listings integer;
  reports_total integer;
  upheld integer;
  dismissed integer;
  hidden integer;
  restored integer;
  created_total integer;
  created_pending integer;
begin
  if actor is null or not public.is_reviewer() then
    raise exception 'not_reviewer' using errcode = '42501';
  end if;
  select count(*) into active_listings from public.businesses where status in ('approved', 'under_review');
  select count(*), count(*) filter (where status = 'upheld'), count(*) filter (where status = 'dismissed')
    into reports_total, upheld, dismissed from public.business_reports;
  select count(*) filter (where from_status = 'approved' and to_status = 'under_review'),
         count(*) filter (where from_status = 'under_review' and to_status = 'approved'),
         count(*) filter (where from_status is null),
         count(*) filter (where from_status is null and to_status = 'pending')
    into hidden, restored, created_total, created_pending from public.business_review_log;
  return jsonb_build_object(
    'avg_seconds_to_publish', (select round(extract(epoch from avg(published_at - created_at)))
                                 from public.businesses where published_at is not null and created_at is not null),
    'pending_rate_pct', case when created_total = 0 then null
                             else round(created_pending * 100.0 / created_total, 1) end,
    'answers_total', (select count(*) from public.business_confirmations),
    'listings_with_answer_pct', case when active_listings = 0 then null else round(
        (select count(distinct business_id) from public.business_confirmations) * 100.0 / active_listings, 1) end,
    'verified_30d_pct', (select round(count(*) filter (where verified_at is not null) * 100.0 / nullif(count(*), 0), 1)
                           from public.businesses
                          where status in ('approved', 'under_review') and published_at <= now() - interval '30 days'),
    'reports_per_100_listings', case when active_listings = 0 then null
                                     else round(reports_total * 100.0 / active_listings, 1) end,
    'report_confirmation_rate_pct', case when upheld + dismissed = 0 then null
                                         else round(upheld * 100.0 / (upheld + dismissed), 1) end,
    'hidden_total', hidden,
    'restored_total', restored,
    'false_positive_pct', case when hidden = 0 then null else round(restored * 100.0 / hidden, 1) end,
    'cases_per_week', coalesce((select jsonb_agg(jsonb_build_object('week', w, 'cases', n) order by w desc)
        from (select date_trunc('week', created_at)::date w, count(*) n
                from public.business_review_log
               where actor_role = 'reviewer' and created_at >= now() - interval '8 weeks'
               group by 1) s), '[]'::jsonb));
end $$;
revoke all on function public.get_trust_metrics() from public, anon;
grant execute on function public.get_trust_metrics() to authenticated;

commit;
