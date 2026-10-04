-- Unify — the academic year, and what to say about it.
--
-- The university publishes one table a year: orientation week, teaching weeks,
-- the two midterm checkpoints, the exam session, the wrap-up, the break. Until
-- now Unify knew only that a semester had a start and an end, so it could say
-- "the semester hasn't started yet" and nothing else. A student could not learn
-- from the app that midterms begin on Monday.
--
-- Holidays already exist as their own table and stay there: a day off can fall
-- inside a teaching week, so it overlaps a period rather than replacing one.

create type public.period_kind as enum (
  'orientation',  -- Ҳафтаи шиносоӣ ва дастурдиҳӣ
  'teaching',     -- Ҳафтаи таълимии назариявӣ
  'midterm',      -- Санҷиши фосилавӣ (Р/1, Р/2)
  'exams',        -- Давраи сессияи имтиҳонӣ
  'review',       -- Ҷамъбасти сессия ва дарсҳои иловагӣ
  'break'         -- Таътил ва давраи сессияи иловагӣ
);

create table public.semester_periods (
  id uuid primary key default gen_random_uuid(),
  semester_id uuid not null
    references public.semesters (id) on delete cascade,
  kind public.period_kind not null,
  name text not null,
  start_date date not null,
  -- Inclusive, like holidays: a one-day period has the same start and end.
  end_date date not null,
  constraint semester_periods_dates check (end_date >= start_date)
);

create index semester_periods_semester_idx
  on public.semester_periods (semester_id, start_date);

-- "Make sure there's no conflict" — enforced here rather than promised.
--
-- A day belongs to exactly one kind of week, so two periods of the same
-- semester may not share a date. An exclusion constraint says that once and
-- the database keeps it, whether the rows arrive from the admin panel, a CSV
-- import or psql at three in the morning.
create extension if not exists btree_gist with schema extensions;

alter table public.semester_periods
  add constraint semester_periods_no_overlap
  exclude using gist (
    semester_id with =,
    daterange(start_date, end_date, '[]') with &&
  );

-- Two holidays may not overlap each other either, for the same reason. They
-- may still overlap a period: a public holiday inside a teaching week is the
-- normal case, not a conflict.
alter table public.holidays
  add constraint holidays_no_overlap
  exclude using gist (
    semester_id with =,
    daterange(start_date, end_date, '[]') with &&
  );

-- ------------------------------------------------------------------ access --

alter table public.semester_periods enable row level security;

create policy semester_periods_select on public.semester_periods
  for select to authenticated using (true);

grant select on public.semester_periods to authenticated;

-- ------------------------------------------------------------------ writes --

create or replace function public.upsert_period(p_period jsonb)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid := nullif(p_period ->> 'id', '')::uuid;
begin
  perform private.assert_admin();

  insert into public.semester_periods (
    id, semester_id, kind, name, start_date, end_date
  )
  values (
    coalesce(v_id, gen_random_uuid()),
    (p_period ->> 'semester_id')::uuid,
    (p_period ->> 'kind')::public.period_kind,
    p_period ->> 'name',
    (p_period ->> 'start_date')::date,
    (p_period ->> 'end_date')::date
  )
  on conflict (id) do update
    set semester_id = excluded.semester_id,
        kind = excluded.kind,
        name = excluded.name,
        start_date = excluded.start_date,
        end_date = excluded.end_date
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.delete_period(p_period_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform private.assert_admin();
  delete from public.semester_periods where id = p_period_id;
end;
$$;

-- Replaces a whole semester's calendar in one transaction.
--
-- The year arrives as one table, so it is published as one table. Doing it row
-- by row would leave the overlap constraint tripping over the half of the old
-- calendar that had not been deleted yet.
create or replace function public.set_semester_calendar(
  p_semester_id uuid,
  p_periods jsonb,
  p_holidays jsonb default '[]'::jsonb
)
returns int
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_count int;
begin
  perform private.assert_admin();

  delete from public.semester_periods where semester_id = p_semester_id;
  delete from public.holidays where semester_id = p_semester_id;

  insert into public.semester_periods (
    semester_id, kind, name, start_date, end_date
  )
  select
    p_semester_id,
    (e ->> 'kind')::public.period_kind,
    e ->> 'name',
    (e ->> 'start_date')::date,
    (e ->> 'end_date')::date
  from jsonb_array_elements(coalesce(p_periods, '[]'::jsonb)) as e;

  get diagnostics v_count = row_count;

  insert into public.holidays (semester_id, name, start_date, end_date)
  select
    p_semester_id,
    e ->> 'name',
    (e ->> 'start_date')::date,
    (e ->> 'end_date')::date
  from jsonb_array_elements(coalesce(p_holidays, '[]'::jsonb)) as e;

  return v_count;
end;
$$;

grant execute on function public.upsert_period(jsonb) to authenticated;
grant execute on function public.delete_period(uuid) to authenticated;
grant execute on function public.set_semester_calendar(uuid, jsonb, jsonb)
  to authenticated;

select private.lock_public_functions();
