-- Unify — close the hole Supabase's default privileges left open.
--
-- Found by probing the live project straight after the first deploy: an
-- unauthenticated POST to /rest/v1/rpc/set_admin_code returned 204 and set the
-- admin code. Anyone holding the publishable key — which ships inside the APK,
-- so it is public by design — could have taken admin mode and, because setting
-- the code signs out every other admin device, locked the real owner out.
--
-- Why 20261003000002_security.sql did not already stop it. Supabase configures
-- *default privileges* on schema `public` that grant ALL on tables and EXECUTE
-- on functions to `anon` and `authenticated` as each object is created. A
-- `revoke` only touches objects that already exist. The tables were created in
-- migration 1, before the revoke, so they were covered — but every function in
-- migrations 3 and 4 was created *after* it, and each one silently picked up
-- EXECUTE for `anon` the moment it was defined.
--
-- Most of those functions survived that on their own, because they open with
-- `private.assert_admin()` and a caller with no session is not an admin.
-- `set_admin_code` was the exception: it deliberately allows a null
-- `auth.uid()` so the owner can do first setup in the SQL editor, which meant
-- the EXECUTE grant was the only thing between the public internet and the
-- admin code.
--
-- So this migration does three things:
--   1. neutralises the defaults, so nothing added later is exposed again;
--   2. takes back what they already handed out;
--   3. stops `set_admin_code` trusting a null `auth.uid()` by itself, and adds
--      the missing admin checks to two functions that lacked them.
--
-- Readme §11 is unchanged by any of this — this is the same rule, enforced.

-- ------------------------------------------------- 1. the defaults themselves

-- Objects created by `postgres`, which is what migrations run as.
alter default privileges in schema public
  revoke execute on functions from public, anon, authenticated;
alter default privileges in schema public
  revoke all on tables from anon, authenticated;
alter default privileges in schema public
  revoke all on sequences from anon, authenticated;

-- The same defaults exist a second time for objects created by `supabase_admin`
-- — which is what the dashboard's table editor uses. Clearing those needs
-- membership in that role, which `postgres` may not have, so a failure here is
-- tolerated rather than fatal: it only means a table made in the dashboard
-- would start out readable, and every table Unify uses comes from a migration.
do $$
begin
  execute 'alter default privileges for role supabase_admin in schema public '
       || 'revoke execute on functions from public, anon, authenticated';
  execute 'alter default privileges for role supabase_admin in schema public '
       || 'revoke all on tables from anon, authenticated';
  execute 'alter default privileges for role supabase_admin in schema public '
       || 'revoke all on sequences from anon, authenticated';
exception
  when insufficient_privilege then
    raise notice
      'could not clear supabase_admin default privileges; tables created in '
      'the dashboard will need their grants checked by hand';
end;
$$;

-- -------------------------------------------- 2. what they already handed out

-- PUBLIC holds an implicit EXECUTE on every function ever created; `anon` holds
-- one from the defaults above. `authenticated` keeps the explicit grants made
-- at the end of migrations 3 and 4, which a revoke aimed at the other two does
-- not disturb.
revoke execute on all functions in schema public from public;
revoke execute on all functions in schema public from anon;

revoke all on all tables in schema public from anon;
revoke all on all sequences in schema public from anon;

-- --------------------------------------------------------- 3. the functions

-- Sets the admin code.
--
-- Two ways in, and now exactly two:
--   * an admin inside the app — `auth.uid()` is theirs and `is_admin()` is true;
--   * the owner in the SQL editor for first setup — no session at all.
--
-- The second is the one that needed shoring up. A call arriving through the
-- API also has no `auth.uid()` when nobody is signed in, and that is
-- indistinguishable from the SQL editor by `auth.uid()` alone. It is not
-- indistinguishable by connection: PostgREST reaches the database as
-- `authenticator` and sets its own request settings, while the SQL editor
-- arrives as `postgres` with none. So the no-session path now insists on the
-- latter, and the EXECUTE grant above is no longer the only lock on the door.
create or replace function public.set_admin_code(new_code text)
returns void
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_norm text;
begin
  if auth.uid() is null then
    if session_user = 'authenticator'
       or current_setting('request.method', true) is not null
       or current_setting('request.jwt.claims', true) is not null then
      -- Readme §11: one generic refusal. This says no more than a wrong code
      -- does, so the admin path still cannot be probed for.
      raise exception 'only an admin can change the admin code'
        using errcode = '42501';
    end if;
  elsif not public.is_admin() then
    raise exception 'only an admin can change the admin code'
      using errcode = '42501';
  end if;

  v_norm := public.normalize_code(new_code);

  if length(v_norm) < 12 then
    raise exception 'the admin code must be at least 12 characters'
      using errcode = '22023';
  end if;

  insert into private.admin_secret (id, code_hash, updated_at)
  values (true, extensions.crypt(v_norm, extensions.gen_salt('bf', 10)), now())
  on conflict (id) do update
    set code_hash = excluded.code_hash,
        updated_at = now();

  -- Changing the code signs out every other admin device.
  delete from public.admins
  where auth.uid() is null
     or user_id <> auth.uid();
end;
$$;

grant execute on function public.set_admin_code(text) to authenticated;

-- `snapshot_courses` reads any course's whole timetable with the definer's
-- rights, so it walks straight past the row-level security that keeps students
-- in their own course. It is only ever called from inside `publish_timetable`
-- and `restore_version`, both of which assert admin first, so asserting again
-- costs nothing and closes it to a signed-in student who knows a course id.
create or replace function public.snapshot_courses(p_course_ids uuid[])
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_result jsonb;
begin
  perform private.assert_admin();

  select coalesce(
    jsonb_object_agg(
      c.id::text,
      jsonb_build_object(
        'short_name', c.short_name,
        'lessons', coalesce(l.lessons, '[]'::jsonb)
      )
    ),
    '{}'::jsonb
  )
  into v_result
  from public.courses c
  left join lateral (
    select jsonb_agg(to_jsonb(x) - 'id' - 'course_id') as lessons
    from public.lessons x
    where x.course_id = c.id
  ) l on true
  where c.id = any (p_course_ids);

  return v_result;
end;
$$;

-- Same reasoning: only `create_course` and `regenerate_join_code` call it, both
-- after asserting admin. On its own it read the join codes of every course to
-- check for collisions.
create or replace function public.generate_join_code()
returns text
language plpgsql
volatile
security definer
set search_path = public, pg_temp
as $$
declare
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_code text;
  v_i int;
begin
  perform private.assert_admin();

  loop
    v_code := '';
    for v_i in 1 .. 6 loop
      v_code := v_code
        || substr(v_alphabet, 1 + floor(random() * length(v_alphabet))::int, 1);
    end loop;
    exit when not exists (
      select 1 from public.courses where join_code = v_code
    );
  end loop;
  return v_code;
end;
$$;

-- The linter's one remaining complaint: a function with no search_path of its
-- own resolves names against the caller's. `normalize_code` is neither a
-- definer nor a reader of tables, so nothing could be hijacked through it, but
-- pinning it costs nothing.
create or replace function public.normalize_code(code text)
returns text
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select upper(regexp_replace(coalesce(code, ''), '[^A-Za-z0-9]', '', 'g'));
$$;

grant execute on function public.normalize_code(text) to authenticated;
grant execute on function public.generate_join_code() to authenticated;
