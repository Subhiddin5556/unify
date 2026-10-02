-- Unify — redeeming a code, and setting the admin code.

-- Normalises a typed code the same way the app does: uppercase, letters and
-- digits only. A student can paste "cs-2a 26" out of a message and it works.
create or replace function public.normalize_code(code text)
returns text
language sql
immutable
as $$
  select upper(regexp_replace(coalesce(code, ''), '[^A-Za-z0-9]', '', 'g'));
$$;

-- Checks a typed code and acts on it.
--
-- Readme §11:
--   1. normalise;
--   2. a matching active course join code creates or updates the membership;
--   3. otherwise, if it is 12+ characters, compare against the admin hash;
--   4. otherwise record the failure and return **one generic error**.
--
-- Step 4 is the important one. A wrong course code and a wrong admin code give
-- exactly the same answer, so probing cannot tell you the admin path exists.
create or replace function public.redeem_code(code text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user uuid := auth.uid();
  v_norm text;
  v_ip inet;
  v_course public.courses%rowtype;
  v_hash text;
  v_device_failures int;
  v_ip_attempts int;
begin
  if v_user is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  v_norm := public.normalize_code(code);

  -- The caller's address, if the gateway passed one on.
  begin
    v_ip := nullif(
      split_part(
        coalesce(
          current_setting('request.headers', true)::json ->> 'x-forwarded-for',
          ''
        ),
        ',', 1
      ),
      ''
    )::inet;
  exception
    when others then
      v_ip := null;
  end;

  -- Five failed attempts per device per fifteen minutes.
  select count(*) into v_device_failures
  from private.code_attempts
  where user_id = v_user
    and not success
    and created_at > now() - interval '15 minutes';

  if v_device_failures >= 5 then
    insert into private.code_attempts (user_id, ip, code_length, success)
    values (v_user, v_ip, length(v_norm), false);
    return jsonb_build_object('result', 'rate_limited');
  end if;

  -- Long codes are also limited per address: ten an hour. Course codes are
  -- deliberately **not**, because a whole campus shares one address and
  -- limiting them would lock out a lecture hall.
  if length(v_norm) >= 12 and v_ip is not null then
    select count(*) into v_ip_attempts
    from private.code_attempts
    where ip = v_ip
      and code_length >= 12
      and created_at > now() - interval '1 hour';

    if v_ip_attempts >= 10 then
      insert into private.code_attempts (user_id, ip, code_length, success)
      values (v_user, v_ip, length(v_norm), false);
      return jsonb_build_object('result', 'rate_limited');
    end if;
  end if;

  -- A course code.
  select * into v_course
  from public.courses
  where join_code = v_norm
    and not archived;

  if found then
    insert into public.memberships (user_id, course_id)
    values (v_user, v_course.id)
    on conflict (user_id) do update
      set course_id = excluded.course_id,
          subgroup = 0,
          joined_at = now(),
          last_seen_at = now();

    insert into private.code_attempts (user_id, ip, code_length, success)
    values (v_user, v_ip, length(v_norm), true);

    return jsonb_build_object(
      'result', 'course',
      'course', jsonb_build_object(
        'id', v_course.id,
        'short_name', v_course.short_name,
        'title', v_course.title,
        'has_subgroups', v_course.has_subgroups,
        'updated_at', v_course.updated_at
      )
    );
  end if;

  -- Otherwise it is only worth comparing against the admin hash if it is long
  -- enough to be one.
  if length(v_norm) >= 12 then
    select code_hash into v_hash from private.admin_secret where id;

    if v_hash is not null and extensions.crypt(v_norm, v_hash) = v_hash then
      insert into public.admins (user_id)
      values (v_user)
      on conflict (user_id) do nothing;

      insert into private.code_attempts (user_id, ip, code_length, success)
      values (v_user, v_ip, length(v_norm), true);

      return jsonb_build_object('result', 'admin');
    end if;
  end if;

  insert into private.code_attempts (user_id, ip, code_length, success)
  values (v_user, v_ip, length(v_norm), false);

  return jsonb_build_object('result', 'rejected');
end;
$$;

grant execute on function public.redeem_code(text) to authenticated;

-- Sets the admin code.
--
-- Runnable by an admin inside the app, or by the owner in the Supabase SQL
-- editor for first setup — where there is no `auth.uid()` at all.
create or replace function public.set_admin_code(new_code text)
returns void
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_norm text;
begin
  if auth.uid() is not null and not public.is_admin() then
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

-- Keeps "students active in the last 30 days" honest without storing anything
-- about who they are.
create or replace function public.touch_membership()
returns void
language sql
security definer
set search_path = public, pg_temp
as $$
  update public.memberships
  set last_seen_at = now()
  where user_id = auth.uid();
$$;

grant execute on function public.touch_membership() to authenticated;
