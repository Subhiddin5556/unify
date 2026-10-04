-- Unify — count a phone once, however often it leaves and comes back.
--
-- A device's anonymous auth user is created on first launch and lives in app
-- storage, so an uninstall destroys it. Reinstalling brings the same student
-- back as a stranger and strands the old membership row, so "students in the
-- last 30 days" climbs with every reinstall and a group of twenty can read as
-- thirty. Joining, leaving and rejoining has the same shape.
--
-- So a membership now carries a hash of Android's per-app device id. The raw
-- id never leaves the phone and the hash is salted, so what is stored here can
-- answer exactly one question — is this the same phone as that row — and
-- nothing else about anybody. Readme §11 is unchanged: no names, no emails, no
-- phone numbers.
--
-- The model ("Pixel 7", "SM-A525F") is a label shared by hundreds of thousands
-- of phones. It is here so a device count can be read as something more useful
-- than a number, and it identifies a kind of device, never a person.

alter table public.memberships
  add column if not exists device_hash text,
  add column if not exists device_model text;

-- One row per phone per course. A phone that reinstalls and rejoins replaces
-- its own row instead of adding a second one.
create unique index if not exists memberships_one_per_device
  on public.memberships (device_hash)
  where device_hash is not null;

comment on column public.memberships.device_hash is
  'Salted SHA-256 of Android''s per-app device id. Dedupes reinstalls. Not '
  'reversible and not an identifier for anything outside Unify.';

-- `redeem_code`, with the device it was typed on.
--
-- Everything else about it is unchanged — the same normalisation, the same
-- rate limits, the same single generic rejection. The one addition is that
-- before inserting a membership it clears any other row claiming the same
-- phone, which is what stops a reinstall counting twice.
create or replace function public.redeem_code(
  code text,
  p_device_hash text default null,
  p_device_model text default null
)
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

  select * into v_course
  from public.courses
  where join_code = v_norm
    and not archived;

  if found then
    -- This phone's previous life, if it had one. Without this the old row
    -- survives under a dead auth user and is counted for another 30 days.
    if p_device_hash is not null then
      delete from public.memberships
      where device_hash = p_device_hash
        and user_id <> v_user;
    end if;

    insert into public.memberships (
      user_id, course_id, device_hash, device_model
    )
    values (v_user, v_course.id, p_device_hash, p_device_model)
    on conflict (user_id) do update
      set course_id = excluded.course_id,
          subgroup = 0,
          joined_at = now(),
          last_seen_at = now(),
          device_hash = coalesce(excluded.device_hash, memberships.device_hash),
          device_model = coalesce(
            excluded.device_model, memberships.device_model
          );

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

-- The old one-argument shape is gone: every caller passes the device now, and
-- leaving it callable would quietly keep creating undeduplicated rows.
drop function if exists public.redeem_code(text);

-- Admins read the device column; students never do. It is not in their column
-- grant, and the grant on `memberships` only ever covered their own row.
grant execute on function public.redeem_code(text, text, text) to authenticated;

select private.lock_public_functions();
