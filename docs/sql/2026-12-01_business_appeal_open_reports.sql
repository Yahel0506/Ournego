-- Follow-up of OUR-167 / OUR-168 from the first on-device test round.
-- Apply after 2026-11-30_business_abuse_detection.sql.
--
-- * An owner can also ask moderation to review an `approved` listing that has
--   open reports (the reports did not hide it yet), not only a hidden one. The
--   appeal puts the case first in `list_report_cases`. It is cleared when the
--   reports are resolved or the listing leaves `approved` / `under_review`.
-- * `get_business_verification_progress` also returns `window_days`, the length
--   of the time criterion, so the app can draw its progress bar.
begin;

create or replace function private.reset_business_appeal()
returns trigger language plpgsql set search_path = pg_catalog, public
as $$
begin
  if new.status is distinct from old.status
     and (new.status not in ('approved', 'under_review')
          or (old.status = 'under_review' and new.status = 'approved')) then
    new.appeal_requested_at := null;
  end if;
  return new;
end $$;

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
  if not (biz.status = 'under_review'
          or (biz.status = 'approved' and exists (
                select 1 from public.business_reports r
                 where r.business_id = p_business_id and r.status = 'open'))) then
    raise exception 'not_appealable' using errcode = 'P0001';
  end if;
  if biz.appeal_requested_at is null then
    update public.businesses set appeal_requested_at = now() where business_id = p_business_id;
    insert into public.business_review_log(business_id, actor_id, actor_role, from_status, to_status, reason)
    values (p_business_id, actor, 'owner', biz.status, biz.status, 'appeal');
  end if;
  return jsonb_build_object('business_id', p_business_id, 'appealed', true);
end $$;
revoke all on function public.appeal_business_review(uuid) from public, anon;
grant execute on function public.appeal_business_review(uuid) to authenticated;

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
    -- The reset trigger clears the appeal when the status changes.
    update public.businesses set status = 'withdrawn', rejection_reason = reason
     where business_id = p_business_id;
    update public.business_reports set status = 'upheld', resolved_at = now(), resolved_by = actor
     where business_id = p_business_id and status = 'open';
  else
    if biz.status = 'under_review' then
      update public.businesses set status = 'approved' where business_id = p_business_id;
    else
      update public.businesses set appeal_requested_at = null where business_id = p_business_id;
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

create or replace function public.get_business_verification_progress(p_business_id uuid)
returns jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, private, auth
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
    'window_days', ceil(extract(epoch from cfg.confirmation_window) / 86400)::integer,
    'days_remaining', case when biz.published_at is null then 0
      else greatest(0, ceil(extract(epoch from (biz.published_at + cfg.confirmation_window - now())) / 86400))::integer end,
    'verified', biz.verified_at is not null);
end $$;
revoke all on function public.get_business_verification_progress(uuid) from public, anon;
grant execute on function public.get_business_verification_progress(uuid) to authenticated;

commit;
