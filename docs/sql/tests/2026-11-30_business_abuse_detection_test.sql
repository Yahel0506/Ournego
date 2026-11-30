-- OUR-169 abuse detection, reputation and metrics checks. Run after
-- 2026-11-30_business_abuse_detection.sql (or with it, in the same transaction,
-- removing its begin/commit); everything rolls back.
begin;

-- Accounts: u01 owner, u02 reviewer, u03..u12 and u23..u29 voters created 40 days
-- apart, u13..u17 created within the same day, u18..u21 reporters, u22 plain user.
insert into auth.users(id, aud, role, email, created_at) select
  ('00000000-0000-0000-0000-0000001690' || lpad(n::text, 2, '0'))::uuid, 'authenticated', 'authenticated',
  'u' || n || '@test.invalid',
  case when n between 13 and 17 then timestamptz '2000-06-01 00:00:00+00' + (n - 13) * interval '1 hour'
       else timestamptz '2000-01-01 00:00:00+00' + n * interval '40 days' end
  from generate_series(1, 29) n;
insert into public.users(id, has_profile, name) select
  ('00000000-0000-0000-0000-0000001690' || lpad(n::text, 2, '0'))::uuid, true, 'U' || n from generate_series(1, 29) n;
insert into public.reviewers(user_id) values ('00000000-0000-0000-0000-000000169002');
insert into public.businesses(business_id, owner_id, name, type, address, latitude, longitude, images, status, published_at)
select ('00000000-0000-0000-0000-0000000169b' || n)::uuid, '00000000-0000-0000-0000-000000169001', 'B' || n,
       1, 'Ciudad Guzmán', 19.7086, -103.4641, array[''], 'approved', now() - interval '8 days'
  from generate_series(1, 6) n;

create function pg_temp.uid(n int) returns uuid language sql as
$$ select ('00000000-0000-0000-0000-0000001690' || lpad(n::text, 2, '0'))::uuid $$;
create function pg_temp.biz(n int) returns uuid language sql as
$$ select ('00000000-0000-0000-0000-0000000169b' || n)::uuid $$;
-- A counted `yes` inserted by the database owner, answered `days_ago` days ago.
create function pg_temp.yes(u int, b int, days_ago numeric) returns void language sql as
$$ insert into public.business_confirmations(business_id, user_id, answer, counted, created_at)
   values (pg_temp.biz(b), pg_temp.uid(u), 'yes', true, now() - days_ago * interval '1 day') $$;
create function pg_temp.as_user(u int) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', pg_temp.uid(u)::text, true);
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
create function pg_temp.paused(b int) returns boolean language sql as
$$ select verification_paused from public.businesses where business_id = pg_temp.biz(b) $$;
create function pg_temp.verified(b int) returns boolean language sql as
$$ select verified_at is not null from public.businesses where business_id = pg_temp.biz(b) $$;
create function pg_temp.signal(b int) returns text language sql as
$$ select signal from public.business_abuse_flags where business_id = pg_temp.biz(b) and resolved_at is null $$;

-- Clean listing: five answers on different days from accounts of different ages.
select pg_temp.yes(n, 1, 7 - n) from generate_series(3, 7) n;
select pg_temp.check(not pg_temp.paused(1) and pg_temp.verified(1), 'organic confirmations verify');

-- Burst: five answers within minutes from accounts of different ages.
select pg_temp.yes(n, 2, 0) from generate_series(8, 12) n;
select pg_temp.check(pg_temp.paused(2) and not pg_temp.verified(2), 'burst pauses');
select pg_temp.check(pg_temp.signal(2) = 'burst', 'burst flag');
select pg_temp.check((select count(*) from public.business_review_log
  where business_id = pg_temp.biz(2) and actor_role = 'system' and reason = 'verification_paused') = 1, 'pause logged');

-- Accounts created in the same day, answers spread over days.
select pg_temp.yes(n, 3, 20 - n) from generate_series(13, 17) n;
select pg_temp.check(pg_temp.paused(3) and pg_temp.signal(3) = 'same_period', 'same-period accounts pause');

-- Same group of accounts on several listings of the same owner.
select pg_temp.yes(n, 4, 2 * (27 - n) + 3) from generate_series(23, 27) n;
select pg_temp.check(not pg_temp.paused(4), 'first listing of the group is clean');
select pg_temp.yes(n, 5, 2 * (27 - n) + 4) from generate_series(23, 26) n;
select pg_temp.yes(28, 5, 1);
select pg_temp.check(pg_temp.paused(5) and pg_temp.signal(5) = 'owner_group', 'shared group pauses');

-- Moderation: list, keep, release; everything is logged.
select pg_temp.as_user(22);
select pg_temp.check(pg_temp.fails($$select public.get_trust_metrics()$$, '42501'), 'metrics are for reviewers');
select pg_temp.check(pg_temp.fails($$select public.resolve_abuse_flag(1, true)$$, '42501'), 'plain user cannot resolve flags');
select pg_temp.as_user(2);
select pg_temp.check((select count(*) from jsonb_array_elements(public.list_report_cases()) c
  where jsonb_array_length(c->'flags') > 0) >= 4, 'flags appear in the moderation list');
select public.resolve_abuse_flag((select id from public.business_abuse_flags where business_id = pg_temp.biz(2)), false);
select public.resolve_abuse_flag((select id from public.business_abuse_flags where business_id = pg_temp.biz(3)), true);
select pg_temp.as_admin();
select pg_temp.check(pg_temp.paused(2), 'kept pause stays');
select pg_temp.check(not pg_temp.paused(3), 'released pause ends');
select pg_temp.check((select count(*) from public.business_review_log where business_id = pg_temp.biz(2) and reason = 'pause_kept' and actor_role = 'reviewer') = 1, 'keep is logged');
select pg_temp.check((select count(*) from public.business_review_log where business_id = pg_temp.biz(3) and reason = 'pause_released') = 1, 'release is logged');
-- The released listing is judged again only on newer answers: no new flag.
select pg_temp.yes(29, 3, 0);
select pg_temp.check(pg_temp.signal(3) is null and not pg_temp.paused(3), 'released ring is not flagged again');

-- Reputation: a reporter with three dismissed reports and none upheld stops counting.
insert into public.business_reports(business_id, reporter_id, reason, status, counted, resolved_at)
select pg_temp.biz(6), pg_temp.uid(18), 'closed', 'dismissed', true, now() from generate_series(1, 3);
select pg_temp.check(private.reporter_discounted(pg_temp.uid(18)), 'bad reporter is discounted');
select pg_temp.check(not private.reporter_discounted(pg_temp.uid(19)), 'new reporter is not');
select pg_temp.as_user(18); select public.submit_business_report(pg_temp.biz(6), 'no_exists');
select pg_temp.as_user(19); select public.submit_business_report(pg_temp.biz(6), 'no_exists');
select pg_temp.as_user(20); select public.submit_business_report(pg_temp.biz(6), 'no_exists');
select pg_temp.as_admin();
select pg_temp.check((select status from public.businesses where business_id = pg_temp.biz(6)) = 'approved', 'discounted reporter does not count');
select pg_temp.as_user(21); select public.submit_business_report(pg_temp.biz(6), 'no_exists');
select pg_temp.as_admin();
select pg_temp.check((select status from public.businesses where business_id = pg_temp.biz(6)) = 'under_review', 'three valid reporters hide');
-- An upheld report clears the record.
insert into public.business_reports(business_id, reporter_id, reason, status, counted, resolved_at)
values (pg_temp.biz(1), pg_temp.uid(18), 'no_exists', 'upheld', true, now());
select pg_temp.check(not private.reporter_discounted(pg_temp.uid(18)), 'an upheld report clears the discount');

-- Metrics: read only, with every key of the plan.
select pg_temp.as_user(2);
select pg_temp.check((public.get_trust_metrics()) ?& array['avg_seconds_to_publish','pending_rate_pct','listings_with_answer_pct',
  'verified_30d_pct','reports_per_100_listings','report_confirmation_rate_pct','false_positive_pct','cases_per_week'], 'metrics keys');
select pg_temp.check((public.get_trust_metrics()->>'hidden_total')::int >= 1, 'hidden count');
select pg_temp.as_admin();

select 'OUR-169 checks passed' as result;
rollback;
