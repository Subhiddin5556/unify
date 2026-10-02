-- Unify — schema.
--
-- The two layers of readme §7 are `lessons` (the weekly timetable) and
-- `lesson_changes` (one-day overrides). Everything else sits around them:
-- the semester, its holidays, and the bell schedule.
--
-- Privacy, readme §11: no names, emails or phone numbers are stored anywhere.
-- A student is an anonymous auth user with a membership row, and nothing else.

create extension if not exists pgcrypto with schema extensions;

create type public.lesson_type as enum (
  'lecture', 'seminar', 'lab', 'practice', 'other'
);

create type public.week_parity as enum ('all', 'odd', 'even');

create type public.change_kind as enum ('cancelled', 'modified', 'extra');

-- One course code opens exactly one of these.
create table public.courses (
  id uuid primary key default gen_random_uuid(),
  short_name text not null unique,
  title text not null,
  join_code text not null unique,
  has_subgroups boolean not null default false,
  archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Six characters from an alphabet with no look-alikes, so a code can be read
  -- aloud and copied by hand.
  constraint courses_join_code_shape
    check (join_code ~ '^[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{6}$')
);

create table public.semesters (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  start_date date not null,
  end_date date not null,
  -- Universities disagree about which way to count, so this flips parity.
  week1_is_odd boolean not null default true,
  is_current boolean not null default false,
  constraint semesters_dates check (end_date >= start_date)
);

-- At most one semester is the current one.
create unique index semesters_single_current
  on public.semesters (is_current)
  where is_current;

create table public.holidays (
  id uuid primary key default gen_random_uuid(),
  semester_id uuid references public.semesters (id) on delete cascade,
  name text not null,
  start_date date not null,
  -- Inclusive: a one-day holiday has the same start and end.
  end_date date not null,
  constraint holidays_dates check (end_date >= start_date)
);

create index holidays_dates_idx on public.holidays (start_date, end_date);

create table public.bell_periods (
  number int primary key,
  start_time time not null,
  end_time time not null,
  constraint bell_periods_times check (end_time > start_time)
);

-- The weekly timetable. One row is one lesson that repeats every week.
create table public.lessons (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses (id) on delete cascade,
  weekday int not null,
  start_time time not null,
  end_time time not null,
  subject text not null,
  type public.lesson_type not null default 'lecture',
  room text,
  building text,
  teacher text,
  week public.week_parity not null default 'all',
  -- 0 means the whole group.
  subgroup int not null default 0,
  notes text,
  constraint lessons_weekday check (weekday between 1 and 7),
  constraint lessons_subgroup check (subgroup in (0, 1, 2)),
  constraint lessons_times check (end_time > start_time)
);

create index lessons_course_weekday_idx on public.lessons (course_id, weekday);

-- One-day overrides: a lesson cancelled, modified, or an extra lesson added.
create table public.lesson_changes (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses (id) on delete cascade,
  date date not null,
  lesson_id uuid references public.lessons (id) on delete cascade,
  kind public.change_kind not null,
  new_start_time time,
  new_end_time time,
  new_subject text,
  new_type public.lesson_type,
  new_room text,
  new_building text,
  new_teacher text,
  subgroup int not null default 0,
  note text,
  created_at timestamptz not null default now(),
  constraint lesson_changes_subgroup check (subgroup in (0, 1, 2)),
  -- An extra lesson has no parent; cancelling or modifying needs one.
  constraint lesson_changes_parent check (
    (kind = 'extra' and lesson_id is null)
    or (kind <> 'extra' and lesson_id is not null)
  ),
  -- An extra lesson must carry enough to be rendered at all.
  constraint lesson_changes_extra_complete check (
    kind <> 'extra'
    or (
      new_start_time is not null
      and new_end_time is not null
      and new_subject is not null
    )
  ),
  constraint lesson_changes_new_times check (
    new_start_time is null
    or new_end_time is null
    or new_end_time > new_start_time
  )
);

create index lesson_changes_course_date_idx
  on public.lesson_changes (course_id, date);

create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  -- Null means everyone.
  course_ids uuid[],
  created_at timestamptz not null default now()
);

create index announcements_created_idx
  on public.announcements (created_at desc);

-- Every publish and edit saves one of these, so any of them can be restored.
create table public.timetable_versions (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  summary text not null,
  course_ids uuid[] not null default '{}',
  snapshot jsonb not null
);

create index timetable_versions_created_idx
  on public.timetable_versions (created_at desc);

-- A device belongs to one course. This is the whole of a student's identity.
create table public.memberships (
  user_id uuid primary key references auth.users (id) on delete cascade,
  course_id uuid not null references public.courses (id) on delete cascade,
  subgroup int not null default 0,
  joined_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  constraint memberships_subgroup check (subgroup in (0, 1, 2))
);

create index memberships_course_idx on public.memberships (course_id);

create table public.admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

-- Admin-only key/value settings, such as the Google Sheets link.
create table public.app_settings (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz not null default now()
);

-- Not exposed through the API at all.
create schema if not exists private;

-- The admin code's bcrypt hash. One row, enforced by the primary key.
create table private.admin_secret (
  id boolean primary key default true,
  code_hash text not null,
  updated_at timestamptz not null default now(),
  constraint admin_secret_single_row check (id)
);

-- Every code attempt, for rate limiting.
create table private.code_attempts (
  id bigint generated always as identity primary key,
  user_id uuid,
  ip inet,
  code_length int not null,
  success boolean not null,
  created_at timestamptz not null default now()
);

create index code_attempts_user_time_idx
  on private.code_attempts (user_id, created_at desc);

create index code_attempts_ip_time_idx
  on private.code_attempts (ip, created_at desc);
