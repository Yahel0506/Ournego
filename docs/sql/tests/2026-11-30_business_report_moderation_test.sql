-- OUR-168 report moderation checks. Run after 2026-11-30_business_report_moderation.sql
-- (or with it, in the same transaction, removing its begin/commit); rolls back.
begin;

insert into auth.users(id, aud, role, email, created_at) select
  ('00000000-0000-0000-0000-00000016800' || n)::uuid, 'authenticated', 'authenticated',
  'u' || n || '@test.invalid', '2000-01-01 00:00:00+00' from generate_series(1, 7) n;
insert into public.users(id, has_profile, name) select
  ('00000000-0000-0000-0000-00000016800' || n)::uuid, true, 'U' || n from generate_series(1, 7) n;
-- u1 owner, u2 reviewer, u3..u5 reporters, u6 plain user, u7 owner of its own hidden listing and reviewer.
insert into public.reviewers(user_id) values
 ('00000000-0000-0000-0000-000000168002'), ('00000000-0000-0000-0000-000000168007');
insert into public.businesses(business_id, owner_id, name, type, address, latitude, longitude, images, status, published_at) values
 ('00000000-0000-0000-0000-0000000168b1','00000000-0000-0000-0000-000000168001','Dismiss',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days'),
 ('00000000-0000-0000-0000-0000000168b2','00000000-0000-0000-0000-000000168001','Uphold',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days'),
 ('00000000-0000-0000-0000-0000000168b3','00000000-0000-0000-0000-000000168001','Soft',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days'),
 ('00000000-0000-0000-0000-0000000168b4','00000000-0000-0000-0000-000000168007','Own',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'under_review',now() - interval '8 days');

create function pg_temp.as_user(u int) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', ('00000000-0000-0000-0000-00000016800' || u)::text, true);
  execute 'set local role authenticated';
end $$;
create function pg_temp.as_admin() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claim.sub', '', true);
end $$;
create function pg_temp.check(ok boolean, msg text) returns void language plpgsql as
$$ begin if not coalesce(ok, false) then raise exception 'FAILED: %', msg; end if; end $$;
create function pg_temp.fails(sql text, code text) returns boolean language plpgsql as $$
begin
  begin execute sql; return false;
  exception when others then return sqlstate = code or sqlerrm = code; end;
end $$;
create function pg_temp.status_of(b uuid) returns text language sql as
$$ select status::text from public.businesses where business_id = b $$;

-- Hide two listings with three counted no_exists reports each.
select pg_temp.as_user(u), public.submit_business_report(b, 'no_exists')
  from (values ('00000000-0000-0000-0000-0000000168b1'::uuid), ('00000000-0000-0000-0000-0000000168b2'::uuid)) v(b),
       generate_series(3, 5) u;
select pg_temp.as_admin();
select pg_temp.check(pg_temp.status_of('00000000-0000-0000-0000-0000000168b1') = 'under_review', 'b1 hidden by reports');
-- A soft report stays open on an approved listing.
select pg_temp.as_user(3), public.submit_business_report('00000000-0000-0000-0000-0000000168b3', 'closed', null);
select pg_temp.as_admin();

-- Appeals: only the owner, only while hidden, once.
select pg_temp.as_user(6);
select pg_temp.check(pg_temp.fails($$select public.appeal_business_review('00000000-0000-0000-0000-0000000168b2')$$, '42501'), 'non-owner cannot appeal');
select pg_temp.as_user(1);
select pg_temp.check(pg_temp.fails($$select public.appeal_business_review('00000000-0000-0000-0000-0000000168b3')$$, 'P0001'), 'approved listing cannot appeal');
select public.appeal_business_review('00000000-0000-0000-0000-0000000168b2');
select public.appeal_business_review('00000000-0000-0000-0000-0000000168b2');
select pg_temp.check((select count(*) from public.business_review_log
  where business_id = '00000000-0000-0000-0000-0000000168b2' and reason = 'appeal') = 1, 'one appeal per situation');
select pg_temp.check((public.get_business_open_report_summary('00000000-0000-0000-0000-0000000168b2')->>'no_exists')::int = 3, 'owner summary');
select pg_temp.as_user(6);
select pg_temp.check(pg_temp.fails($$select public.get_business_open_report_summary('00000000-0000-0000-0000-0000000168b2')$$, '42501'), 'summary is owner only');

-- Reviewer list: appealed case first, grouped, reporter counts.
select pg_temp.check(pg_temp.fails($$select public.list_report_cases()$$, '42501'), 'plain user cannot list cases');
select pg_temp.as_user(2);
select pg_temp.check(public.list_report_cases()->0->>'business_id' = '00000000-0000-0000-0000-0000000168b2', 'appeal first');
select pg_temp.check(jsonb_array_length(public.list_report_cases()) = 4, 'four open cases');
select pg_temp.check((select (c->>'reporters')::int from jsonb_array_elements(public.list_report_cases()) c
  where c->>'business_id' = '00000000-0000-0000-0000-0000000168b1') = 3, 'three reporters');

-- Resolution rights.
select pg_temp.as_user(6);
select pg_temp.check(pg_temp.fails($$select public.resolve_business_reports('00000000-0000-0000-0000-0000000168b1','dismiss')$$, '42501'), 'plain user cannot resolve');
select pg_temp.as_user(7);
select pg_temp.check(pg_temp.fails($$select public.resolve_business_reports('00000000-0000-0000-0000-0000000168b4','dismiss')$$, '42501'), 'reviewer cannot resolve own business');
select pg_temp.as_user(2);
select pg_temp.check(pg_temp.fails($$select public.resolve_business_reports('00000000-0000-0000-0000-0000000168b2','uphold')$$, '23514'), 'uphold needs a reason');

-- Dismiss restores the listing and clears the appeal.
select public.resolve_business_reports('00000000-0000-0000-0000-0000000168b2', 'dismiss');
select pg_temp.as_admin();
select pg_temp.check(pg_temp.status_of('00000000-0000-0000-0000-0000000168b2') = 'approved', 'dismiss restores');
select pg_temp.check((select appeal_requested_at is null from public.businesses where business_id = '00000000-0000-0000-0000-0000000168b2'), 'appeal cleared');
select pg_temp.check((select count(*) from public.business_reports where business_id = '00000000-0000-0000-0000-0000000168b2'
  and status = 'dismissed' and resolved_by = '00000000-0000-0000-0000-000000168002' and resolved_at is not null) = 3, 'reports dismissed');
select pg_temp.check((select count(*) from public.business_review_log where business_id = '00000000-0000-0000-0000-0000000168b2'
  and from_status = 'under_review' and to_status = 'approved' and actor_role = 'reviewer') = 1, 'dismissal logged');

-- Uphold withdraws with the reason the owner sees.
select pg_temp.as_user(2);
select public.resolve_business_reports('00000000-0000-0000-0000-0000000168b1', 'uphold', 'Negocio inexistente');
select pg_temp.as_admin();
select pg_temp.check(pg_temp.status_of('00000000-0000-0000-0000-0000000168b1') = 'withdrawn', 'uphold withdraws');
select pg_temp.check((select rejection_reason from public.businesses where business_id = '00000000-0000-0000-0000-0000000168b1') = 'Negocio inexistente', 'reason stored');
select pg_temp.check((select count(*) from public.business_reports where business_id = '00000000-0000-0000-0000-0000000168b1' and status = 'upheld') = 3, 'reports upheld');
select pg_temp.check((select count(*) from public.business_review_log where business_id = '00000000-0000-0000-0000-0000000168b1'
  and to_status = 'withdrawn' and reason = 'Negocio inexistente') = 1, 'withdrawal logged with reason');

-- A soft report: dismissal keeps the listing approved and is logged.
select pg_temp.as_user(2);
select public.resolve_business_reports('00000000-0000-0000-0000-0000000168b3', 'dismiss');
select pg_temp.as_admin();
select pg_temp.check(pg_temp.status_of('00000000-0000-0000-0000-0000000168b3') = 'approved', 'soft dismissal keeps approved');
select pg_temp.check((select count(*) from public.business_review_log where business_id = '00000000-0000-0000-0000-0000000168b3' and reason = 'reports_dismissed') = 1, 'soft dismissal logged');
select pg_temp.as_user(2);
select pg_temp.check(pg_temp.fails($$select public.resolve_business_reports('00000000-0000-0000-0000-0000000168b3','dismiss')$$, 'P0001'), 'closed case cannot be resolved twice');
select pg_temp.as_admin();

select 'OUR-168 checks passed' as result;
rollback;
