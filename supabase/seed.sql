-- Unify — seed data for **local development only**.
--
-- `supabase db reset` runs this after the migrations. It is never applied to a
-- real project: the development admin code below is public, written down in
-- START.md, and must never be the code a real university uses.
--
-- The owner sets the real admin code during setup with:
--     select public.set_admin_code('your own long private code');

-- The development admin code. Documented, deliberately not secret.
select public.set_admin_code('UNIFYDEVADMIN2026');

insert into public.semesters (name, start_date, end_date, week1_is_odd, is_current)
values ('Autumn semester', date '2026-09-01', date '2026-12-20', true, true);

insert into public.holidays (semester_id, name, start_date, end_date)
select id, 'Autumn break', date '2026-10-26', date '2026-10-30'
from public.semesters
where is_current;

insert into public.bell_periods (number, start_time, end_time)
values
  (1, time '08:00', time '09:20'),
  (2, time '09:30', time '10:50'),
  (3, time '11:00', time '12:20'),
  (4, time '13:00', time '14:20'),
  (5, time '14:30', time '15:50'),
  (6, time '16:00', time '17:20');

insert into public.courses (short_name, title, join_code, has_subgroups)
values
  ('CS-2A', 'Computer Science · Year 2 · Group A', 'DEMO26', true),
  ('CS-2B', 'Computer Science · Year 2 · Group B', 'CSBTWO', true),
  ('MATH-1A', 'Mathematics · Year 1 · Group A', 'MATH26', false);

-- The same week the app's demo mode shows, so a local backend and a demo build
-- look like the same university.
insert into public.lessons (
  course_id, weekday, start_time, end_time, subject, type,
  room, building, teacher, week, subgroup, notes
)
select
  c.id,
  v.weekday,
  v.start_time,
  v.end_time,
  v.subject,
  v.type::public.lesson_type,
  v.room,
  v.building,
  v.teacher,
  v.week::public.week_parity,
  v.subgroup,
  v.notes
from (
  values
    ('CS-2A', 1, time '08:00', time '09:20', 'Linear Algebra', 'lecture', '204', 'Main', 'Dr. Elena Vasquez', 'all', 0, null),
    ('CS-2A', 1, time '09:30', time '10:50', 'Data Structures', 'lecture', '204', 'Main', 'Prof. Adrian Holt', 'all', 0, null),
    ('CS-2A', 1, time '11:00', time '12:20', 'Data Structures', 'lab', 'Lab 3', 'Science', 'Marcus Reed', 'all', 1, 'Bring a laptop'),
    ('CS-2A', 1, time '11:00', time '12:20', 'Data Structures', 'lab', 'Lab 4', 'Science', 'Marcus Reed', 'all', 2, 'Bring a laptop'),
    ('CS-2A', 2, time '09:30', time '10:50', 'Discrete Mathematics', 'lecture', '206', 'Main', 'Dr. Samuel Osei', 'all', 0, null),
    ('CS-2A', 2, time '11:00', time '12:20', 'Discrete Mathematics', 'seminar', '206', 'Main', 'Dr. Samuel Osei', 'all', 0, null),
    ('CS-2A', 2, time '13:00', time '14:20', 'Academic English', 'practice', '101', 'Main', 'Johanna Lindqvist', 'all', 1, null),
    ('CS-2A', 2, time '14:30', time '15:50', 'Academic English', 'practice', '101', 'Main', 'Johanna Lindqvist', 'all', 2, null),
    ('CS-2A', 3, time '08:00', time '09:20', 'Computer Architecture', 'lecture', '204', 'Main', 'Dr. Priya Nair', 'all', 0, null),
    ('CS-2A', 3, time '09:30', time '10:50', 'Computer Architecture', 'lab', 'Lab 3', 'Science', 'Dr. Priya Nair', 'odd', 0, null),
    ('CS-2A', 3, time '09:30', time '10:50', 'Operating Systems', 'seminar', '312', 'Science', 'Prof. Adrian Holt', 'even', 0, null),
    ('CS-2A', 3, time '11:00', time '12:20', 'Linear Algebra', 'seminar', '204', 'Main', 'Dr. Elena Vasquez', 'all', 0, null),
    ('CS-2A', 4, time '09:30', time '10:50', 'Operating Systems', 'lecture', '312', 'Science', 'Prof. Adrian Holt', 'all', 0, null),
    ('CS-2A', 4, time '11:00', time '12:20', 'Operating Systems', 'lab', 'Lab 4', 'Science', 'Marcus Reed', 'all', 1, null),
    ('CS-2A', 4, time '13:00', time '14:20', 'Operating Systems', 'lab', 'Lab 4', 'Science', 'Marcus Reed', 'all', 2, null),
    ('CS-2A', 5, time '08:00', time '09:20', 'Discrete Mathematics', 'lecture', '206', 'Main', 'Dr. Samuel Osei', 'all', 0, null),
    ('CS-2A', 5, time '09:30', time '10:50', 'Data Structures', 'seminar', '204', 'Main', 'Prof. Adrian Holt', 'all', 0, null),
    ('CS-2A', 5, time '11:00', time '12:20', 'Physical Education', 'practice', 'Gym', 'Sports', 'Coach Daniel Ferreira', 'all', 0, 'Meet at the north entrance'),
    ('CS-2A', 6, time '09:30', time '10:50', 'Research Methods', 'lecture', '206', 'Main', 'Dr. Samuel Osei', 'odd', 0, null),
    ('CS-2B', 1, time '09:30', time '10:50', 'Linear Algebra', 'lecture', '205', 'Main', 'Dr. Elena Vasquez', 'all', 0, null),
    ('CS-2B', 1, time '11:00', time '12:20', 'Data Structures', 'lecture', '205', 'Main', 'Prof. Adrian Holt', 'all', 0, null),
    ('CS-2B', 2, time '08:00', time '09:20', 'Computer Architecture', 'lecture', '205', 'Main', 'Dr. Priya Nair', 'all', 0, null),
    ('CS-2B', 3, time '09:30', time '10:50', 'Discrete Mathematics', 'lecture', '206', 'Main', 'Dr. Samuel Osei', 'all', 0, null),
    ('CS-2B', 4, time '08:00', time '09:20', 'Operating Systems', 'lecture', '312', 'Science', 'Prof. Adrian Holt', 'all', 0, null),
    ('CS-2B', 5, time '09:30', time '10:50', 'Physical Education', 'practice', 'Gym', 'Sports', 'Coach Daniel Ferreira', 'all', 0, null),
    ('MATH-1A', 1, time '08:00', time '09:20', 'Calculus I', 'lecture', '301', 'Main', 'Dr. Hannah Brecht', 'all', 0, null),
    ('MATH-1A', 2, time '08:00', time '09:20', 'Introduction to Proof', 'lecture', '303', 'Main', 'Prof. Tomas Wilder', 'all', 0, null),
    ('MATH-1A', 3, time '09:30', time '10:50', 'Calculus I', 'lecture', '301', 'Main', 'Dr. Hannah Brecht', 'all', 0, null),
    ('MATH-1A', 4, time '09:30', time '10:50', 'Academic English', 'practice', '101', 'Main', 'Johanna Lindqvist', 'all', 0, null),
    ('MATH-1A', 5, time '11:00', time '12:20', 'Physical Education', 'practice', 'Gym', 'Sports', 'Coach Daniel Ferreira', 'all', 0, null)
) as v (
  course, weekday, start_time, end_time, subject, type,
  room, building, teacher, week, subgroup, notes
)
join public.courses c on c.short_name = v.course;

insert into public.announcements (title, body, course_ids)
values (
  'Library opens an hour earlier',
  'From Monday the main library opens at 07:00 on weekdays, so the reading rooms are available before the first class.',
  null
);
