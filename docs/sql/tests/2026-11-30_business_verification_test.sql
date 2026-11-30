-- OUR-167 verification mark checks. Run after 2026-11-30_business_verification.sql
-- (or with it, in the same transaction, removing its begin/commit); everything
-- rolls back. Any failed check raises an exception.
begin;

insert into auth.users(id, aud, role, email, created_at) select
  ('00000000-0000-0000-0000-00000016700' || n)::uuid, 'authenticated', 'authenticated',
  'u' || n || '@test.invalid', '2000-01-01 00:00:00+00' from generate_series(1, 8) n;
insert into public.users(id, has_profile, name) select
  ('00000000-0000-0000-0000-00000016700' || n)::uuid, true, 'U' || n from generate_series(1, 8) n;
-- u1 owns the listings; u2..u8 answer.
insert into public.businesses(business_id, owner_id, name, type, address, latitude, longitude, images, status, published_at) values
 ('00000000-0000-0000-0000-0000000167b1','00000000-0000-0000-0000-000000167001','Old',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days'),
 ('00000000-0000-0000-0000-0000000167b2','00000000-0000-0000-0000-000000167001','Young',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '1 day'),
 ('00000000-0000-0000-0000-0000000167b3','00000000-0000-0000-0000-000000167001','Ratio',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days'),
 ('00000000-0000-0000-0000-0000000167b4','00000000-0000-0000-0000-000000167001','Paused',1,'Ciudad Guzmán',19.7086,-103.4641,array[''],'approved',now() - interval '8 days');
update public.businesses set verification_paused = true
 where business_id = '00000000-0000-0000-0000-0000000167b4';

create function pg_temp.conf(u int, b uuid, a text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', ('00000000-0000-0000-0000-00000016700' || u)::text, true);
  execute 'set local role authenticated';
  perform public.submit_business_confirmation(b, a);
  execute 'reset role';
  -- Back to the database owner without a session, like the service role.
  perform set_config('request.jwt.claim.sub', '', true);
end $$;
create function pg_temp.verified(b uuid) returns boolean language sql as
$$ select verified_at is not null from public.businesses where business_id = b $$;
create function pg_temp.logged(b uuid, r text) returns integer language sql as
$$ select count(*)::int from public.business_review_log where business_id = b and actor_role = 'system' and reason = r $$;
create function pg_temp.check(ok boolean, msg text) returns void language plpgsql as
$$ begin if not coalesce(ok, false) then raise exception 'FAILED: %', msg; end if; end $$;

-- 1. Four confirmations are not enough; the fifth grants the mark and logs it.
select pg_temp.conf(n, '00000000-0000-0000-0000-0000000167b1', 'yes') from generate_series(2, 5) n;
select pg_temp.check(not pg_temp.verified('00000000-0000-0000-0000-0000000167b1'), '4 yes must not verify');
select pg_temp.conf(6, '00000000-0000-0000-0000-0000000167b1', 'yes');
select pg_temp.check(pg_temp.verified('00000000-0000-0000-0000-0000000167b1'), '5 yes verify');
select pg_temp.check(pg_temp.logged('00000000-0000-0000-0000-0000000167b1', 'verified') = 1, 'grant is logged once');

-- 2. Time criterion: five yes on a one-day-old listing wait for the window.
select pg_temp.conf(n, '00000000-0000-0000-0000-0000000167b2', 'yes') from generate_series(2, 6) n;
select pg_temp.check(not pg_temp.verified('00000000-0000-0000-0000-0000000167b2'), 'too young');
update public.businesses set published_at = now() - interval '8 days'
 where business_id = '00000000-0000-0000-0000-0000000167b2';
select private.recompute_all_business_trust();
select pg_temp.check(pg_temp.verified('00000000-0000-0000-0000-0000000167b2'), 'cron pass grants after the window');

-- 3. An open report revokes the mark; dismissing it restores it.
insert into public.business_reports(business_id, reporter_id, reason, counted)
values ('00000000-0000-0000-0000-0000000167b1','00000000-0000-0000-0000-000000167007','closed', true);
select pg_temp.check(not pg_temp.verified('00000000-0000-0000-0000-0000000167b1'), 'open report revokes');
select pg_temp.check(pg_temp.logged('00000000-0000-0000-0000-0000000167b1', 'verification_revoked') = 1, 'revocation is logged');
update public.business_reports set status = 'dismissed', resolved_at = now()
 where business_id = '00000000-0000-0000-0000-0000000167b1';
select pg_temp.check(pg_temp.verified('00000000-0000-0000-0000-0000000167b1'), 'dismissed report restores');

-- 4. 5 yes + 2 no_exists is 28 % >= 20 %: no mark. (Two answers do not hide.)
select pg_temp.conf(n, '00000000-0000-0000-0000-0000000167b3', 'yes') from generate_series(2, 6) n;
select pg_temp.check(pg_temp.verified('00000000-0000-0000-0000-0000000167b3'), '5 yes verify before any no');
select pg_temp.conf(n, '00000000-0000-0000-0000-0000000167b3', 'no_exists') from generate_series(7, 8) n;
select pg_temp.check(not pg_temp.verified('00000000-0000-0000-0000-0000000167b3'), 'no_exists ratio revokes');

-- 5. A paused listing never gets the mark.
select pg_temp.conf(n, '00000000-0000-0000-0000-0000000167b4', 'yes') from generate_series(2, 6) n;
select pg_temp.check(not pg_temp.verified('00000000-0000-0000-0000-0000000167b4'), 'paused never verifies');

-- 6. Leaving approved revokes it on the next evaluation.
update public.businesses set status = 'under_review' where business_id = '00000000-0000-0000-0000-0000000167b2';
select private.recompute_business_trust('00000000-0000-0000-0000-0000000167b2');
select pg_temp.check(not pg_temp.verified('00000000-0000-0000-0000-0000000167b2'), 'under_review revokes');

-- 7. Owner progress: aggregates only; other accounts cannot read it.
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000167001', true);
set local role authenticated;
select pg_temp.check((public.get_business_verification_progress('00000000-0000-0000-0000-0000000167b1')->>'confirmations')::int = 5
  and (public.get_business_verification_progress('00000000-0000-0000-0000-0000000167b1')->>'required')::int = 5
  and (public.get_business_verification_progress('00000000-0000-0000-0000-0000000167b1')->>'verified')::boolean, 'owner progress');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000167002', true);
do $$ begin
  begin perform public.get_business_verification_progress('00000000-0000-0000-0000-0000000167b1');
    raise exception 'FAILED: non-owner read progress';
  exception when sqlstate '42501' then null; end;
end $$;
reset role;

-- 8. An owner cannot set the mark by hand.
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000167001', true);
set local role authenticated;
update public.businesses set verified_at = now() where business_id = '00000000-0000-0000-0000-0000000167b4';
reset role;
select pg_temp.check(not pg_temp.verified('00000000-0000-0000-0000-0000000167b4'), 'owner cannot self-verify');

select 'OUR-167 checks passed' as result;
rollback;
