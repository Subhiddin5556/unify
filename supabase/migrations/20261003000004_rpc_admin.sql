-- Unify — the admin write API.
--
-- Readme §11: only admins write, and every timetable write goes through one of
-- these. They validate their input and save a version in the same transaction,
-- which is what makes "publish" atomic and "restore" possible.

-- Raises unless the caller is an admin. Every function below starts with this.
create or replace function private.assert_admin()
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not public.is_admin() then
    raise exception 'admins only' using errcode = '42501';
  end if;
end;
$$;

-- A fresh join code, from the alphabet with no look-alike characters.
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

-- The admin's course list, join codes included, with how many students are on
-- each. This is the only way a join code leaves the database.
create or replace function public.admin_courses()
returns table (
  id uuid,
  short_name text,
  title text,
  join_code text,
  has_subgroups boolean,
  archived boolean,
  student_count bigint,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();
  return query
    select
      c.id,
      c.short_name,
      c.title,
      c.join_code,
      c.has_subgroups,
      c.archived,
      count(m.user_id) as student_count,
      c.updated_at
    from public.courses c
    left join public.memberships m on m.course_id = c.id
    group by c.id
    order by c.short_name;
end;
$$;

create or replace function public.create_course(
  p_short_name text,
  p_title text,
  p_has_subgroups boolean default false,
  p_join_code text default null
)
returns public.courses
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_course public.courses%rowtype;
  v_code text;
begin
  perform private.assert_admin();

  v_code := coalesce(
    nullif(public.normalize_code(p_join_code), ''),
    public.generate_join_code()
  );

  insert into public.courses (short_name, title, has_subgroups, join_code)
  values (trim(p_short_name), trim(p_title), p_has_subgroups, v_code)
  returning * into v_course;

  return v_course;
end;
$$;

-- The old code stops working; students already joined keep their membership.
create or replace function public.regenerate_join_code(p_course_id uuid)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_code text;
begin
  perform private.assert_admin();

  v_code := public.generate_join_code();

  update public.courses
  set join_code = v_code, updated_at = now()
  where id = p_course_id;

  if not found then
    raise exception 'no such course' using errcode = 'P0002';
  end if;

  return v_code;
end;
$$;

create or replace function public.archive_course(
  p_course_id uuid,
  p_archived boolean default true
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();

  update public.courses
  set archived = p_archived, updated_at = now()
  where id = p_course_id;
end;
$$;

-- The timetable of the named courses, as stored. Used for version snapshots and
-- for the import preview's "before".
create or replace function public.snapshot_courses(p_course_ids uuid[])
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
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
  from public.courses c
  left join lateral (
    select jsonb_agg(to_jsonb(x) - 'id' - 'course_id') as lessons
    from public.lessons x
    where x.course_id = c.id
  ) l on true
  where c.id = any (p_course_ids);
$$;

-- Replaces the weekly timetable of the named courses, in one transaction, and
-- saves a version.
--
-- Readme §8: courses in the file are fully replaced; courses not in the file
-- are untouched. One-day changes that pointed at removed lessons go with them,
-- which is exactly what the import preview warned about.
create or replace function public.publish_timetable(
  p_course_ids uuid[],
  p_lessons jsonb,
  p_summary text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_version uuid;
  v_count int;
begin
  perform private.assert_admin();

  if p_course_ids is null or array_length(p_course_ids, 1) is null then
    raise exception 'no courses given' using errcode = '22023';
  end if;

  delete from public.lessons where course_id = any (p_course_ids);

  insert into public.lessons (
    course_id, weekday, start_time, end_time, subject, type,
    room, building, teacher, week, subgroup, notes
  )
  select
    (e ->> 'course_id')::uuid,
    (e ->> 'weekday')::int,
    (e ->> 'start_time')::time,
    (e ->> 'end_time')::time,
    e ->> 'subject',
    coalesce((e ->> 'type')::public.lesson_type, 'lecture'),
    nullif(e ->> 'room', ''),
    nullif(e ->> 'building', ''),
    nullif(e ->> 'teacher', ''),
    coalesce((e ->> 'week')::public.week_parity, 'all'),
    coalesce((e ->> 'subgroup')::int, 0),
    nullif(e ->> 'notes', '')
  from jsonb_array_elements(coalesce(p_lessons, '[]'::jsonb)) as e
  where (e ->> 'course_id')::uuid = any (p_course_ids);

  get diagnostics v_count = row_count;

  update public.courses
  set updated_at = now()
  where id = any (p_course_ids);

  insert into public.timetable_versions (summary, course_ids, snapshot)
  values (
    coalesce(p_summary, v_count || ' lessons published'),
    p_course_ids,
    public.snapshot_courses(p_course_ids)
  )
  returning id into v_version;

  return v_version;
end;
$$;

-- Re-publishes a saved snapshot through exactly the same path as any publish.
create or replace function public.restore_version(p_version_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_snapshot jsonb;
  v_course_ids uuid[];
  v_lessons jsonb;
  v_when timestamptz;
begin
  perform private.assert_admin();

  select snapshot, course_ids, created_at
  into v_snapshot, v_course_ids, v_when
  from public.timetable_versions
  where id = p_version_id;

  if v_snapshot is null then
    raise exception 'no such version' using errcode = 'P0002';
  end if;

  -- Flatten the snapshot back into the shape publish_timetable takes.
  select coalesce(
    jsonb_agg(lesson || jsonb_build_object('course_id', course_key)),
    '[]'::jsonb
  )
  into v_lessons
  from jsonb_each(v_snapshot) as s (course_key, course_value),
       jsonb_array_elements(course_value -> 'lessons') as lesson;

  return public.publish_timetable(
    v_course_ids,
    v_lessons,
    'Restored the timetable of ' || to_char(v_when, 'DD Mon YYYY HH24:MI')
  );
end;
$$;

-- A single lesson in the weekly timetable. Null id inserts.
create or replace function public.upsert_lesson(p_lesson jsonb)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid := nullif(p_lesson ->> 'id', '')::uuid;
  v_course uuid := (p_lesson ->> 'course_id')::uuid;
begin
  perform private.assert_admin();

  if v_id is null then
    insert into public.lessons (
      course_id, weekday, start_time, end_time, subject, type,
      room, building, teacher, week, subgroup, notes
    )
    values (
      v_course,
      (p_lesson ->> 'weekday')::int,
      (p_lesson ->> 'start_time')::time,
      (p_lesson ->> 'end_time')::time,
      p_lesson ->> 'subject',
      coalesce((p_lesson ->> 'type')::public.lesson_type, 'lecture'),
      nullif(p_lesson ->> 'room', ''),
      nullif(p_lesson ->> 'building', ''),
      nullif(p_lesson ->> 'teacher', ''),
      coalesce((p_lesson ->> 'week')::public.week_parity, 'all'),
      coalesce((p_lesson ->> 'subgroup')::int, 0),
      nullif(p_lesson ->> 'notes', '')
    )
    returning id into v_id;
  else
    update public.lessons
    set weekday = (p_lesson ->> 'weekday')::int,
        start_time = (p_lesson ->> 'start_time')::time,
        end_time = (p_lesson ->> 'end_time')::time,
        subject = p_lesson ->> 'subject',
        type = coalesce((p_lesson ->> 'type')::public.lesson_type, 'lecture'),
        room = nullif(p_lesson ->> 'room', ''),
        building = nullif(p_lesson ->> 'building', ''),
        teacher = nullif(p_lesson ->> 'teacher', ''),
        week = coalesce((p_lesson ->> 'week')::public.week_parity, 'all'),
        subgroup = coalesce((p_lesson ->> 'subgroup')::int, 0),
        notes = nullif(p_lesson ->> 'notes', '')
    where id = v_id;
  end if;

  update public.courses set updated_at = now() where id = v_course;
  return v_id;
end;
$$;

create or replace function public.delete_lesson(p_lesson_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();
  delete from public.lessons where id = p_lesson_id;
end;
$$;

-- A one-day change: cancel, modify, or add an extra lesson.
create or replace function public.upsert_change(p_change jsonb)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid := nullif(p_change ->> 'id', '')::uuid;
begin
  perform private.assert_admin();

  insert into public.lesson_changes (
    id, course_id, date, lesson_id, kind,
    new_start_time, new_end_time, new_subject, new_type,
    new_room, new_building, new_teacher, subgroup, note
  )
  values (
    coalesce(v_id, gen_random_uuid()),
    (p_change ->> 'course_id')::uuid,
    (p_change ->> 'date')::date,
    nullif(p_change ->> 'lesson_id', '')::uuid,
    (p_change ->> 'kind')::public.change_kind,
    nullif(p_change ->> 'new_start_time', '')::time,
    nullif(p_change ->> 'new_end_time', '')::time,
    nullif(p_change ->> 'new_subject', ''),
    nullif(p_change ->> 'new_type', '')::public.lesson_type,
    nullif(p_change ->> 'new_room', ''),
    nullif(p_change ->> 'new_building', ''),
    nullif(p_change ->> 'new_teacher', ''),
    coalesce((p_change ->> 'subgroup')::int, 0),
    nullif(p_change ->> 'note', '')
  )
  on conflict (id) do update
    set date = excluded.date,
        lesson_id = excluded.lesson_id,
        kind = excluded.kind,
        new_start_time = excluded.new_start_time,
        new_end_time = excluded.new_end_time,
        new_subject = excluded.new_subject,
        new_type = excluded.new_type,
        new_room = excluded.new_room,
        new_building = excluded.new_building,
        new_teacher = excluded.new_teacher,
        subgroup = excluded.subgroup,
        note = excluded.note
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.delete_change(p_change_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();
  delete from public.lesson_changes where id = p_change_id;
end;
$$;

create or replace function public.create_announcement(
  p_title text,
  p_body text,
  p_course_ids uuid[] default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid;
begin
  perform private.assert_admin();

  insert into public.announcements (title, body, course_ids)
  values (trim(p_title), trim(p_body), p_course_ids)
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.upsert_semester(p_semester jsonb)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid := nullif(p_semester ->> 'id', '')::uuid;
  v_current boolean := coalesce((p_semester ->> 'is_current')::boolean, true);
begin
  perform private.assert_admin();

  -- Only one semester may be current, so stand the others down first.
  if v_current then
    update public.semesters set is_current = false where is_current;
  end if;

  insert into public.semesters (
    id, name, start_date, end_date, week1_is_odd, is_current
  )
  values (
    coalesce(v_id, gen_random_uuid()),
    p_semester ->> 'name',
    (p_semester ->> 'start_date')::date,
    (p_semester ->> 'end_date')::date,
    coalesce((p_semester ->> 'week1_is_odd')::boolean, true),
    v_current
  )
  on conflict (id) do update
    set name = excluded.name,
        start_date = excluded.start_date,
        end_date = excluded.end_date,
        week1_is_odd = excluded.week1_is_odd,
        is_current = excluded.is_current
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.upsert_holiday(p_holiday jsonb)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid := nullif(p_holiday ->> 'id', '')::uuid;
begin
  perform private.assert_admin();

  insert into public.holidays (id, semester_id, name, start_date, end_date)
  values (
    coalesce(v_id, gen_random_uuid()),
    nullif(p_holiday ->> 'semester_id', '')::uuid,
    p_holiday ->> 'name',
    (p_holiday ->> 'start_date')::date,
    (p_holiday ->> 'end_date')::date
  )
  on conflict (id) do update
    set semester_id = excluded.semester_id,
        name = excluded.name,
        start_date = excluded.start_date,
        end_date = excluded.end_date
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.delete_holiday(p_holiday_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();
  delete from public.holidays where id = p_holiday_id;
end;
$$;

-- The bell schedule is replaced wholesale; it is short and always edited whole.
create or replace function public.set_bell_periods(p_periods jsonb)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();

  delete from public.bell_periods;

  insert into public.bell_periods (number, start_time, end_time)
  select
    (e ->> 'number')::int,
    (e ->> 'start_time')::time,
    (e ->> 'end_time')::time
  from jsonb_array_elements(coalesce(p_periods, '[]'::jsonb)) as e;
end;
$$;

create or replace function public.set_app_setting(p_key text, p_value jsonb)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();

  insert into public.app_settings (key, value, updated_at)
  values (p_key, p_value, now())
  on conflict (key) do update
    set value = excluded.value, updated_at = now();
end;
$$;

-- What the admin dashboard shows. No charts, just three numbers.
create or replace function public.admin_stats()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_result jsonb;
begin
  perform private.assert_admin();

  select jsonb_build_object(
    'course_count', (select count(*) from public.courses where not archived),
    'active_students', (
      select count(*) from public.memberships
      where last_seen_at > now() - interval '30 days'
    ),
    'last_published', (
      select max(created_at) from public.timetable_versions
    )
  )
  into v_result;

  return v_result;
end;
$$;

grant execute on function public.admin_courses() to authenticated;
grant execute on function public.admin_stats() to authenticated;
grant execute on function public.archive_course(uuid, boolean) to authenticated;
grant execute on function public.create_announcement(text, text, uuid[]) to authenticated;
grant execute on function public.create_course(text, text, boolean, text) to authenticated;
grant execute on function public.delete_change(uuid) to authenticated;
grant execute on function public.delete_holiday(uuid) to authenticated;
grant execute on function public.delete_lesson(uuid) to authenticated;
grant execute on function public.publish_timetable(uuid[], jsonb, text) to authenticated;
grant execute on function public.regenerate_join_code(uuid) to authenticated;
grant execute on function public.restore_version(uuid) to authenticated;
grant execute on function public.set_app_setting(text, jsonb) to authenticated;
grant execute on function public.set_bell_periods(jsonb) to authenticated;
grant execute on function public.snapshot_courses(uuid[]) to authenticated;
grant execute on function public.upsert_change(jsonb) to authenticated;
grant execute on function public.upsert_holiday(jsonb) to authenticated;
grant execute on function public.upsert_lesson(jsonb) to authenticated;
grant execute on function public.upsert_semester(jsonb) to authenticated;
