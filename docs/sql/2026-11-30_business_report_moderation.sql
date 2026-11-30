-- OUR-168 moderation of reports and appeals (phase F6). Apply after
-- 2026-11-30_business_verification.sql (it relies on its patched status guard).
--
-- * `list_report_cases()` (reviewers only): hidden listings (`under_review`) and
--   approved listings with open reports, grouped by business with reasons,
--   notes and the number of distinct reporters. Appealed cases come first.
-- * `resolve_business_reports(business, decision, reason)` (reviewers only, not
--   for their own business): `dismiss` returns an `under_review` listing to
--   `approved` and marks its open reports `dismissed`; `uphold` withdraws it
--   (reason required, stored in `rejection_reason`) and marks them `upheld`.
--   `resolved_at` / `resolved_by` are filled; the status change is logged by the
--   existing trigger, a dismissal without status change logs `reports_dismissed`.
-- * `appeal_business_review(business)` (owner): one appeal per hidden situation
--   (`appeal_requested_at`, cleared when the listing leaves `under_review`).
-- * `get_business_open_report_summary(business)` (owner): open reports per
--   reason, no identities or notes.
begin;

alter table public.businesses add column if not exists appeal_requested_at timestamptz;

create or replace function private.reset_business_appeal()
returns trigger language plpgsql set search_path = pg_catalog, public
as $$
begin
  if old.status = 'under_review' and new.status is distinct from 'under_review' then
    new.appeal_requested_at := null;
  end if;
  return new;
end $$;
-- Named so it fires after the status guard (triggers run alphabetically).
drop trigger if exists zz_businesses_reset_appeal on public.businesses;
create trigger zz_businesses_reset_appeal before update on public.businesses
  for each row execute function private.reset_business_appeal();

create or replace function public.appeal_business_review(p_business_id uuid)
returns jsonb language plpgsql volatile security definer
set search_path = pg_catalog, public, private, auth
as $$
declare
  actor uuid := private.request_actor();
  biz public.businesses%rowtype;
begin
  if actor is null then raise exception 'not_authenticated' using errcode = '42501'; end if;
  select * into biz from public.businesses
   where business_id = p_business_id and owner_id = actor for update;
  if not found then raise exception 'not_owner' using errcode = '42501'; end if;
  if biz.status <> 'under_review' then raise exception 'not_under_review' using errcode = 'P0001'; end if;
  if biz.appeal_requested_at is null then
    update public.businesses set appeal_requested_at = now() where business_id = p_business_id;
    insert into public.business_review_log(business_id, actor_id, actor_role, from_status, to_status, reason)
    values (p_business_id, actor, 'owner', 'under_review', 'under_review', 'appeal');
  end if;
  return jsonb_build_object('business_id', p_business_id, 'appealed', true);
end $$;
revoke all on function public.appeal_business_review(uuid) from public, anon;
grant execute on function public.appeal_business_review(uuid) to authenticated;

create or replace function public.get_business_open_report_summary(p_business_id uuid)
returns jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, private
as $$
declare actor uuid := private.request_actor();
begin
  if actor is null or not exists (
       select 1 from public.businesses b where b.business_id = p_business_id and b.owner_id = actor) then
    raise exception 'not_owner' using errcode = '42501';
  end if;
  return coalesce((select jsonb_object_agg(reason, total) from (
    select reason, count(*) total from public.business_reports
     where business_id = p_business_id and status = 'open' group by reason) s), '{}'::jsonb);
end $$;
revoke all on function public.get_business_open_report_summary(uuid) from public, anon;
grant execute on function public.get_business_open_report_summary(uuid) to authenticated;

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
        'first_report_at', (select min(r.created_at) from public.business_reports r
                             where r.business_id = b.business_id and r.status = 'open'),
        'reasons', coalesce((select jsonb_agg(jsonb_build_object('reason', g.reason, 'count', g.total, 'notes', g.notes))
          from (select r.reason, count(*) total,
                       coalesce(jsonb_agg(r.note) filter (where r.note is not null), '[]'::jsonb) notes
                  from public.business_reports r
                 where r.business_id = b.business_id and r.status = 'open' group by r.reason) g), '[]'::jsonb)
      ) c
      from public.businesses b
      where b.status = 'under_review'
         or (b.status = 'approved' and exists (
              select 1 from public.business_reports r where r.business_id = b.business_id and r.status = 'open'))
    ) s), '[]'::jsonb);
end $$;
revoke all on function public.list_report_cases() from public, anon;
grant execute on function public.list_report_cases() to authenticated;

create or replace function public.resolve_business_reports(
  p_business_id uuid, p_decision text, p_reason text default null
) returns jsonb language plpgsql volatile security definer
set search_path = pg_catalog, public, private, auth
as $$
declare
  actor uuid := private.request_actor();
  biz public.businesses%rowtype;
  reason text := nullif(btrim(p_reason), '');
  open_count integer;
begin
  if actor is null or not public.is_reviewer() then
    raise exception 'not_reviewer' using errcode = '42501';
  end if;
  if p_decision not in ('dismiss', 'uphold') then
    raise exception 'invalid_decision' using errcode = '22023';
  end if;
  select * into biz from public.businesses where business_id = p_business_id for update;
  if not found then raise exception 'business_not_found' using errcode = 'P0002'; end if;
  if biz.owner_id = actor then raise exception 'own_business' using errcode = '42501'; end if;
  select count(*) into open_count from public.business_reports
   where business_id = p_business_id and status = 'open';
  if biz.status not in ('under_review', 'approved')
     or (biz.status = 'approved' and open_count = 0) then
    raise exception 'case_not_open' using errcode = 'P0001';
  end if;

  if p_decision = 'uphold' then
    if reason is null then raise exception 'reason_required' using errcode = '23514'; end if;
    update public.businesses set status = 'withdrawn', rejection_reason = reason
     where business_id = p_business_id;
    update public.business_reports set status = 'upheld', resolved_at = now(), resolved_by = actor
     where business_id = p_business_id and status = 'open';
  else
    if biz.status = 'under_review' then
      update public.businesses set status = 'approved' where business_id = p_business_id;
    else
      insert into public.business_review_log(business_id, actor_id, actor_role, from_status, to_status, reason)
      values (p_business_id, actor, 'reviewer', 'approved', 'approved', 'reports_dismissed');
    end if;
    update public.business_reports set status = 'dismissed', resolved_at = now(), resolved_by = actor
     where business_id = p_business_id and status = 'open';
    perform private.recompute_business_trust(p_business_id);
  end if;
  return jsonb_build_object('business_id', p_business_id, 'decision', p_decision);
end $$;
revoke all on function public.resolve_business_reports(uuid, text, text) from public, anon;
grant execute on function public.resolve_business_reports(uuid, text, text) to authenticated;

commit;
