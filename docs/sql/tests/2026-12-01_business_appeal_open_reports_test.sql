-- Appeals on approved listings with open reports and the progress window. Run
-- after 2026-12-01_business_appeal_open_reports.sql; rolls back.
begin;

insert into auth.users(id, aud, role, email, created_at) select
  ('00000000-0000-0000-0000-00000017100' || n)::uuid, 'authenticated', 'authenticated',
  'u' || n || '@test.invalid', '2000-01-01 00:00:00+00' from generate_series(1, 4) n;
insert into public.users(id, has_profile, name) select
  ('00000000-0000-0000-0000-00000017100' || n)::uuid, true, 'U' || n from generate_series(1, 4) n;
-- u1 owns everything, u2 reviewer, u3 and u4 plain accounts.
insert into public.reviewers(user_id) values ('00000000-0000-0000-0000-000000171002');
insert into public.businesses(business_id, owner_id, name, type, address, latitude, longitude, images, status, published_at) values
 ('00000000-0000-0000-0000-0000000171a1','00000000-0000-0000-0000-000000171001','Soft',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days'),
 ('00000000-0000-0000-0000-0000000171a2','00000000-0000-0000-0000-000000171001','Clean',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days'),
 ('00000000-0000-0000-0000-0000000171a3','00000000-0000-0000-0000-000000171001','Hidden',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'under_review',now() - interval '8 days');

create function pg_temp.as_user(u int) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', ('00000000-0000-0000-0000-00000017100' || u)::text, true);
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
  exception when others then return sqlstate = code; end;
end $$;
create function pg_temp.appeal_of(b uuid) returns timestamptz language sql as
$$ select appeal_requested_at from public.businesses where business_id = b $$;

-- A soft report stays open on the approved listing.
select pg_temp.as_user(3), public.submit_business_report('00000000-0000-0000-0000-0000000171a1', 'closed', null);
select pg_temp.as_admin();

-- Appeal rules: owner only, needs open reports (or a hidden listing), once.
select pg_temp.as_user(4);
select pg_temp.check(pg_temp.fails($$select public.appeal_business_review('00000000-0000-0000-0000-0000000171a1')$$, '42501'), 'non-owner cannot appeal');
select pg_temp.as_user(1);
select pg_temp.check(pg_temp.fails($$select public.appeal_business_review('00000000-0000-0000-0000-0000000171a2')$$, 'P0001'), 'clean approved listing cannot appeal');
select public.appeal_business_review('00000000-0000-0000-0000-0000000171a1');
select public.appeal_business_review('00000000-0000-0000-0000-0000000171a1');
select pg_temp.as_admin();
select pg_temp.check(pg_temp.appeal_of('00000000-0000-0000-0000-0000000171a1') is not null, 'appeal stored');
select pg_temp.check((select count(*) from public.business_review_log
  where business_id = '00000000-0000-0000-0000-0000000171a1' and reason = 'appeal'
    and from_status = 'approved' and to_status = 'approved') = 1, 'one appeal log row');

-- Hidden listings can still appeal.
select pg_temp.as_user(1);
select public.appeal_business_review('00000000-0000-0000-0000-0000000171a3');
select pg_temp.as_admin();

-- Reviewer sees the appealed soft case first and dismissing clears the appeal.
select pg_temp.as_user(2);
select pg_temp.check(public.list_report_cases()->0->>'appeal_requested_at' is not null, 'appealed case first');
select public.resolve_business_reports('00000000-0000-0000-0000-0000000171a1', 'dismiss', null);
select pg_temp.as_admin();
select pg_temp.check(pg_temp.appeal_of('00000000-0000-0000-0000-0000000171a1') is null, 'dismiss clears the appeal');

-- Upholding a hidden, appealed listing withdraws it and clears the appeal.
select pg_temp.as_user(2);
select public.resolve_business_reports('00000000-0000-0000-0000-0000000171a3', 'uphold', 'Cerró');
select pg_temp.as_admin();
select pg_temp.check(pg_temp.appeal_of('00000000-0000-0000-0000-0000000171a3') is null, 'uphold clears the appeal');

-- Progress carries the length of the time criterion.
select pg_temp.as_user(1);
select pg_temp.check((public.get_business_verification_progress('00000000-0000-0000-0000-0000000171a2')->>'window_days')::int = 7, 'window_days');
select pg_temp.as_admin();

select 'appeal follow-up checks passed' as result;
rollback;
