-- OUR-167 community verification mark (phase F4, and the periodic evaluation of
-- phase F7). Apply after 2026-11-26_business_reports.sql.
--
-- * private.recompute_business_trust(business_id) applies the trust rule with
--   values from private.trust_settings and sets or clears businesses.verified_at.
--   Rule: approved, active, not verification_paused, at least
--   `confirmation_days` counted `yes` answers from distinct accounts (the column
--   name is historical: it is a number of confirmations), `confirmation_window`
--   since published_at, no open report, and fewer than `confirmation_ratio`
--   `no_exists` among counted yes/no_exists answers.
-- * It runs from triggers on business_confirmations and business_reports and
--   from pg_cron every 30 minutes (time criterion).
-- * Grants and revocations are written to business_review_log as `system` rows
--   with from_status = to_status and reason `verified` / `verification_revoked`.
-- * get_business_verification_progress(business_id) gives the owner aggregate
--   progress only (no identities).
-- * The status guard (private.enforce_listing_trust) is patched in place so the
--   database owner may change only verified_at, verification_paused and
--   appeal_requested_at while status stays the same.
-- * The listings approved before the community model had no published_at
--   (reviewed_at was null): they get created_at, so a listing older than 14 days
--   is "old" (no "Nuevo" label) and is judged by the same rule.
begin;

do $$
declare
  def text := pg_get_functiondef('private.enforce_listing_trust()'::regprocedure);
  marker text := '  was_reviewer:=old.owner_id is distinct from uid and public.is_reviewer();';
  bypass text := $b$  -- OUR-167: trust bookkeeping written by security definer functions.
  if caller='postgres' and new.status is not distinct from old.status
     and (to_jsonb(new)-'verified_at'-'verification_paused'-'appeal_requested_at')
         is not distinct from (to_jsonb(old)-'verified_at'-'verification_paused'-'appeal_requested_at') then
    return new;
  end if;
$b$;
begin
  if position('OUR-167' in def) = 0 then
    if position(marker in def) = 0 then raise exception 'guard marker not found'; end if;
    execute replace(def, marker, bypass || marker);
  end if;
end $$;

update public.businesses set published_at = created_at
 where status = 'approved' and published_at is null and created_at is not null;

create or replace function private.recompute_business_trust(p_business_id uuid)
returns boolean language plpgsql volatile security definer
set search_path = pg_catalog, public, private, auth
as $$
declare
  cfg private.trust_settings%rowtype;
  biz public.businesses%rowtype;
  yes_count integer;
  no_count integer;
  open_reports integer;
  eligible boolean;
begin
  select * into strict cfg from private.trust_settings where singleton;
  select * into biz from public.businesses where business_id = p_business_id for update;
  if not found then return false; end if;

  select count(distinct user_id) filter (where answer = 'yes'),
         count(distinct user_id) filter (where answer = 'no_exists')
    into yes_count, no_count
    from public.business_confirmations
   where business_id = p_business_id and counted;
  select count(*) into open_reports from public.business_reports
   where business_id = p_business_id and status = 'open';

  eligible := biz.status = 'approved' and biz.is_active is not false
    and not biz.verification_paused
    and biz.published_at is not null
    and now() >= biz.published_at + cfg.confirmation_window
    and yes_count >= cfg.confirmation_days
    and open_reports = 0
    and no_count::numeric / greatest(yes_count + no_count, 1) < cfg.confirmation_ratio;

  if eligible and biz.verified_at is null then
    update public.businesses set verified_at = now() where business_id = p_business_id;
    insert into public.business_review_log(business_id, actor_id, actor_role, from_status, to_status, reason)
    values (p_business_id, null, 'system', biz.status, biz.status, 'verified');
  elsif not eligible and biz.verified_at is not null then
    update public.businesses set verified_at = null where business_id = p_business_id;
    insert into public.business_review_log(business_id, actor_id, actor_role, from_status, to_status, reason)
    values (p_business_id, null, 'system', biz.status, biz.status, 'verification_revoked');
  end if;
  return eligible;
end $$;
revoke all on function private.recompute_business_trust(uuid) from public, anon, authenticated;

create or replace function private.recompute_all_business_trust()
returns integer language plpgsql volatile security definer
set search_path = pg_catalog, public, private, auth
as $$
declare r record; n integer := 0;
begin
  for r in select business_id from public.businesses
            where verified_at is not null
               or (status = 'approved' and is_active is not false and not verification_paused)
  loop
    perform private.recompute_business_trust(r.business_id);
    n := n + 1;
  end loop;
  return n;
end $$;
revoke all on function private.recompute_all_business_trust() from public, anon, authenticated;

create or replace function private.trigger_recompute_trust()
returns trigger language plpgsql security definer
set search_path = pg_catalog, public, private, auth
as $$
begin
  perform private.recompute_business_trust(new.business_id);
  return null;
end $$;
revoke all on function private.trigger_recompute_trust() from public, anon, authenticated;

drop trigger if exists business_confirmations_recompute on public.business_confirmations;
create trigger business_confirmations_recompute
  after insert on public.business_confirmations
  for each row execute function private.trigger_recompute_trust();
drop trigger if exists business_reports_recompute on public.business_reports;
create trigger business_reports_recompute
  after insert or update of status on public.business_reports
  for each row execute function private.trigger_recompute_trust();

create or replace function public.get_business_verification_progress(p_business_id uuid)
returns jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, private
as $$
declare
  actor uuid := private.request_actor();
  cfg private.trust_settings%rowtype;
  biz public.businesses%rowtype;
begin
  select * into biz from public.businesses where business_id = p_business_id and owner_id = actor;
  if actor is null or not found then raise exception 'not_owner' using errcode = '42501'; end if;
  select * into strict cfg from private.trust_settings where singleton;
  return jsonb_build_object(
    'confirmations', (select count(distinct user_id) from public.business_confirmations
                       where business_id = p_business_id and counted and answer = 'yes'),
    'required', cfg.confirmation_days,
    'days_remaining', case when biz.published_at is null then 0
      else greatest(0, ceil(extract(epoch from (biz.published_at + cfg.confirmation_window - now())) / 86400))::integer end,
    'verified', biz.verified_at is not null);
end $$;
revoke all on function public.get_business_verification_progress(uuid) from public, anon;
grant execute on function public.get_business_verification_progress(uuid) to authenticated;

do $$ begin
  if exists (select 1 from cron.job where jobname = 'recompute-business-trust') then
    perform cron.unschedule('recompute-business-trust');
  end if;
  perform cron.schedule('recompute-business-trust', '*/30 * * * *',
    'select private.recompute_all_business_trust()');
end $$;

select private.recompute_all_business_trust();

commit;
