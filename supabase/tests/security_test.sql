-- Unify — database tests.
--
-- Readme §14 asks for these three things to be proved rather than assumed:
--   * redeem_code succeeds, fails and rate-limits;
--   * students cannot read other courses;
--   * non-admins cannot write.
--
-- Run them with:
--     npx supabase test db
--
-- Everything happens inside one transaction that is rolled back, so running
-- them against a local database leaves nothing behind. Never run them against a
-- real project: they create users and courses.
--
-- NOTE: these were written without a database to run them against — this machine
-- has no Postgres, Docker or Supabase CLI — so they are syntax-checked
-- (tool/check_sql.py) but have not been executed as a pgTAP run. Expect to fix a
-- fixture or two the first time you run them; the assertions are what matter.
--
-- The grant assertions near the end are the exception: those were checked
-- against the live project directly, both as SQL and by firing the actual HTTP
-- requests at /rest/v1/rpc/ with the publishable key. They are here so the
-- fix cannot quietly regress.

begin;

-- `supabase test db` installs pgTAP, but being explicit means this file also
-- runs against a plain psql session.
create extension if not exists pgtap with schema extensions;

-- Somewhere to put the helper below. Supabase's own convention.
create schema if not exists tests;

select plan(30);

-- ---------------------------------------------------------------- fixtures --

-- Two anonymous devices and one that will become an admin.
insert into auth.users (id, instance_id, aud, role, email)
values
  ('11111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', null),
  ('22222222-2222-2222-2222-222222222222', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', null),
  ('33333333-3333-3333-3333-333333333333', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', null);

insert into public.courses (id, short_name, title, join_code, has_subgroups)
values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'TEST-A', 'Test course A', 'TESTAA', false),
  ('aaaaaaaa-0000-0000-0000-000000000002', 'TEST-B', 'Test course B', 'TESTBB', false),
  ('aaaaaaaa-0000-0000-0000-000000000003', 'TEST-C', 'Archived course', 'TESTCC', false);

update public.courses
set archived = true
where short_name = 'TEST-C';

insert into public.lessons (course_id, weekday, start_time, end_time, subject)
values
  ('aaaaaaaa-0000-0000-0000-000000000001', 1, time '08:00', time '09:20', 'Course A lesson'),
  ('aaaaaaaa-0000-0000-0000-000000000002', 1, time '08:00', time '09:20', 'Course B lesson');

select public.set_admin_code('TESTADMINCODE2026');

-- Acts as a signed-in device. PostgREST sets these two on every request.
create or replace function tests.become(user_id uuid)
returns void
language plpgsql
as $$
begin
  perform set_config('role', 'authenticated', true);
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', user_id::text, 'role', 'authenticated')::text,
    true
  );
end;
$$;

-- ------------------------------------------------------------ redeem_code --

select tests.become('11111111-1111-1111-1111-111111111111');

select is(
  (select public.redeem_code('TESTAA') ->> 'result'),
  'course',
  'a valid course code joins the course'
);

select is(
  (select short_name from public.courses
   where id = (select course_id from public.memberships
               where user_id = '11111111-1111-1111-1111-111111111111')),
  'TEST-A',
  'the membership points at the right course'
);

select is(
  (select public.redeem_code('testaa') ->> 'result'),
  'course',
  'a code typed in lower case still works'
);

select is(
  (select public.redeem_code(' test-aa ') ->> 'result'),
  'course',
  'spaces and dashes are ignored, so a pasted code works'
);

select is(
  (select public.redeem_code('TESTCC') ->> 'result'),
  'rejected',
  'an archived course cannot be joined'
);

select is(
  (select public.redeem_code('NOPE12') ->> 'result'),
  'rejected',
  'an unknown code is rejected'
);

-- Readme §11: one generic error, so a wrong admin code is indistinguishable
-- from a wrong course code and the admin path cannot be probed for.
select is(
  (select public.redeem_code('WRONGADMINCODE2026') ->> 'result'),
  'rejected',
  'a wrong long code gives exactly the same answer as a wrong short one'
);

-- --------------------------------------------------------- the rate limit --

select tests.become('22222222-2222-2222-2222-222222222222');

select public.redeem_code('BAD111');
select public.redeem_code('BAD222');
select public.redeem_code('BAD333');
select public.redeem_code('BAD444');
select public.redeem_code('BAD555');

select is(
  (select public.redeem_code('BAD666') ->> 'result'),
  'rate_limited',
  'the sixth failed attempt in fifteen minutes is rate limited'
);

-- And a correct code is refused too, while the limit holds: the limit is on the
-- device, not on the guess.
select is(
  (select public.redeem_code('TESTAA') ->> 'result'),
  'rate_limited',
  'a correct code is still refused while the device is rate limited'
);

-- A different device is unaffected — a whole campus shares one address.
select tests.become('33333333-3333-3333-3333-333333333333');

select is(
  (select public.redeem_code('TESTBB') ->> 'result'),
  'course',
  'another device is not affected by the first one hitting the limit'
);

-- ------------------------------------------------------------- admin code --

select is(
  (select public.redeem_code('TESTADMINCODE2026') ->> 'result'),
  'admin',
  'the admin code unlocks admin mode'
);

select is(
  (select count(*)::int from public.admins
   where user_id = '33333333-3333-3333-3333-333333333333'),
  1,
  'the device is recorded as an admin'
);

-- --------------------------------------------------- students read nothing --

-- Device 1 joined TEST-A. It must see that course's lessons and nothing else.
select tests.become('11111111-1111-1111-1111-111111111111');

select is(
  (select count(*)::int from public.lessons),
  1,
  'a student sees only their own course''s lessons'
);

select is(
  (select subject from public.lessons),
  'Course A lesson',
  'and they are the right ones'
);

select is(
  (select count(*)::int from public.courses),
  1,
  'a student cannot list courses — only their own row comes back'
);

-- Readme §11: students can never see a join code. The column is not granted to
-- them at all, so selecting it is an error rather than a null.
select throws_ok(
  'select join_code from public.courses',
  '42501',
  null,
  'a student cannot select a join code'
);

select is(
  (select count(*)::int from public.timetable_versions),
  0,
  'a student cannot read the version history'
);

select is(
  (select count(*)::int from public.app_settings),
  0,
  'a student cannot read admin settings'
);

-- ---------------------------------------------------- non-admins cannot write --

select throws_ok(
  $$select public.publish_timetable(
      array['aaaaaaaa-0000-0000-0000-000000000001'::uuid],
      '[]'::jsonb
    )$$,
  '42501',
  null,
  'a student cannot publish a timetable'
);

select throws_ok(
  $$select public.create_course('HACK-1', 'Hacked', false, null)$$,
  '42501',
  null,
  'a student cannot create a course'
);

select throws_ok(
  $$select public.regenerate_join_code('aaaaaaaa-0000-0000-0000-000000000001')$$,
  '42501',
  null,
  'a student cannot regenerate a join code'
);

select throws_ok(
  $$select public.set_admin_code('SOMETHINGELSE2026')$$,
  '42501',
  null,
  'a student cannot change the admin code'
);

-- Direct table writes are not granted at all, so this is the deeper guarantee:
-- even if an RPC were missing a check, the table itself refuses.
select throws_ok(
  $$insert into public.lessons (course_id, weekday, start_time, end_time, subject)
    values ('aaaaaaaa-0000-0000-0000-000000000001', 2, time '10:00', time '11:00', 'Injected')$$,
  null,
  null,
  'a student cannot insert a lesson directly'
);

select throws_ok(
  $$delete from public.lessons$$,
  null,
  null,
  'a student cannot delete lessons directly'
);

-- ------------------------------------------- the default-privilege hole (fixed)

-- Regression test for the bug found by probing the first live deploy: an
-- unauthenticated POST to /rest/v1/rpc/set_admin_code returned 204 and set the
-- admin code, because Supabase's default privileges on schema `public` grant
-- EXECUTE on every *newly created* function to `anon`, and the revoke in
-- 20261003000002_security.sql had already run by the time these functions
-- existed. See 20261003000005_fix_function_grants.sql.
--
-- `snapshot_courses` reads any course's timetable with the definer's rights, so
-- a signed-in student knowing a course id could have walked past row-level
-- security entirely. It asserts admin now.
select throws_ok(
  $$select public.snapshot_courses(
      array['aaaaaaaa-0000-0000-0000-000000000002'::uuid]
    )$$,
  '42501',
  null,
  'a student cannot snapshot another course''s timetable'
);

-- Back to the owning role so pgTAP can read its own plan.
reset role;

-- The grant itself, not just the check inside the function. This is the layer
-- that failed: every function below opens with an admin check except
-- `set_admin_code`, which must tolerate a null `auth.uid()` so the owner can do
-- first setup in the SQL editor — so for that one the grant *was* the only lock.
select is(
  (select count(*)::int
     from pg_proc p
     join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and has_function_privilege('anon', p.oid, 'EXECUTE')),
  0,
  'no function in public is callable by anon'
);

select is(
  (select count(*)::int
     from pg_proc p
     join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and has_function_privilege('public', p.oid, 'EXECUTE')),
  0,
  'no function in public carries the implicit PUBLIC execute grant'
);

-- And the app's own path still works, which is what makes the revoke safe:
-- every device signs in anonymously at startup, so it acts as `authenticated`.
select ok(
  has_function_privilege('authenticated', 'public.redeem_code(text)', 'EXECUTE'),
  'a signed-in device can still redeem a code'
);

-- The hazard and its remedy, end to end.
--
-- Clearing Supabase's default privileges (20261003000005) is not enough on its
-- own: Postgres grants EXECUTE on every new function to PUBLIC, and that grant
-- is built in — `alter default privileges ... revoke execute on functions from
-- public` is accepted and does nothing. So a function created right now still
-- arrives reachable, and `private.lock_public_functions()` is what takes it
-- back. Every migration that adds a function ends with that call.
--
-- If the first of these two ever fails, Postgres or Supabase changed the
-- default and the boilerplate can be dropped.
create function public.zz_default_privilege_canary() returns int
  language sql immutable as 'select 1';

select ok(
  has_function_privilege(
    'anon', 'public.zz_default_privilege_canary()', 'EXECUTE'
  ),
  'a new function still arrives callable by anon, hence the lockdown call'
);

select private.lock_public_functions();

select ok(
  not has_function_privilege(
    'anon', 'public.zz_default_privilege_canary()', 'EXECUTE'
  ),
  'private.lock_public_functions() takes that grant back'
);

drop function public.zz_default_privilege_canary();

select * from finish();

rollback;
