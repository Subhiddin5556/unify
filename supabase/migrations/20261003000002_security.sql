-- Unify — row-level security.
--
-- Readme §11, in one sentence: students read only their own course's data and
-- the announcements meant for them, they can never list courses or see a join
-- code, and nobody but an admin writes anything.
--
-- Writes are not granted to anyone. Every write goes through a security-definer
-- RPC that checks `is_admin()` and validates its input, which is what lets a
-- publish save a version in the same transaction.

-- Supabase grants everything on new public tables to anon and authenticated by
-- default. Take it all back, then hand out exactly what is needed.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke all on all functions in schema public from anon, authenticated;

revoke all on schema private from anon, authenticated;
revoke all on all tables in schema private from anon, authenticated;

-- Is the caller an admin?
--
-- Security definer, so it works even though `admins` is locked down.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.admins where user_id = auth.uid()
  );
$$;

-- Which course the caller belongs to. Null if they haven't joined one.
create or replace function public.my_course_id()
returns uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select course_id from public.memberships where user_id = auth.uid();
$$;

grant execute on function public.is_admin() to authenticated;
grant execute on function public.my_course_id() to authenticated;

-- ---------------------------------------------------------------- courses --

alter table public.courses enable row level security;

-- A student sees exactly one course row: their own. There is no policy that
-- lets anyone list the rest, so the join codes of other groups are not merely
-- hidden — they are unreachable.
create policy courses_select on public.courses
  for select to authenticated
  using (id = public.my_course_id() or public.is_admin());

-- `join_code` is deliberately left out of this grant. Row-level security cannot
-- hide a column, so the column grant does it instead: a student's own course row
-- comes back without its code. Admins read codes through admin_courses().
grant select (
  id, short_name, title, has_subgroups, archived, created_at, updated_at
) on public.courses to authenticated;

-- --------------------------------------------------- semester and calendar --

alter table public.semesters enable row level security;
alter table public.holidays enable row level security;
alter table public.bell_periods enable row level security;

create policy semesters_select on public.semesters
  for select to authenticated using (true);
create policy holidays_select on public.holidays
  for select to authenticated using (true);
create policy bell_periods_select on public.bell_periods
  for select to authenticated using (true);

grant select on public.semesters to authenticated;
grant select on public.holidays to authenticated;
grant select on public.bell_periods to authenticated;

-- -------------------------------------------------------------- timetable --

alter table public.lessons enable row level security;
alter table public.lesson_changes enable row level security;

create policy lessons_select on public.lessons
  for select to authenticated
  using (course_id = public.my_course_id() or public.is_admin());

create policy lesson_changes_select on public.lesson_changes
  for select to authenticated
  using (course_id = public.my_course_id() or public.is_admin());

grant select on public.lessons to authenticated;
grant select on public.lesson_changes to authenticated;

-- ---------------------------------------------------------- announcements --

alter table public.announcements enable row level security;

create policy announcements_select on public.announcements
  for select to authenticated
  using (
    course_ids is null
    or public.my_course_id() = any (course_ids)
    or public.is_admin()
  );

grant select on public.announcements to authenticated;

-- ------------------------------------------------------------ memberships --

alter table public.memberships enable row level security;

-- Only ever your own row. Inserting is redeem_code's job.
create policy memberships_select_own on public.memberships
  for select to authenticated using (user_id = auth.uid());

create policy memberships_update_own on public.memberships
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy memberships_delete_own on public.memberships
  for delete to authenticated using (user_id = auth.uid());

grant select, update, delete on public.memberships to authenticated;

-- ----------------------------------------------------------------- admins --

alter table public.admins enable row level security;

create policy admins_select_own on public.admins
  for select to authenticated using (user_id = auth.uid());

-- Leaving admin mode is the user's own business.
create policy admins_delete_own on public.admins
  for delete to authenticated using (user_id = auth.uid());

grant select, delete on public.admins to authenticated;

-- ------------------------------------------------- admin-only read tables --

alter table public.timetable_versions enable row level security;
alter table public.app_settings enable row level security;

create policy timetable_versions_select on public.timetable_versions
  for select to authenticated using (public.is_admin());

create policy app_settings_select on public.app_settings
  for select to authenticated using (public.is_admin());

grant select on public.timetable_versions to authenticated;
grant select on public.app_settings to authenticated;
