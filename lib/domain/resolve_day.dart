import 'dates.dart';
import 'models/dated_lesson.dart';
import 'models/resolved_day.dart';
import 'models/semester.dart';
import 'timetable_data.dart';
import 'week_parity.dart';

/// Works out what one student sees on one date.
///
/// This is the single source of truth described in `docs/architecture.md`. Every screen, the
/// home screen widget and the reminder planner render what this returns, so they
/// can never disagree about whether a class is happening.
///
/// It is pure: same inputs, same output, no clock, no I/O.
///
/// 1. Outside the semester, the day has its own state.
/// 2. Take the lessons the portal placed on that date.
/// 3. Sort by start time.
///
/// It used to be longer, because the timetable used to arrive as a weekly grid
/// plus odd/even parity plus subgroup plus a list of one-day overrides, and a
/// day had to be rebuilt from all four. The portal sends one student's own
/// lessons with their dates already decided, so the only thing left to decide
/// is which of them is today's.
ResolvedDay resolveDay({required DateTime date, required TimetableData data}) {
  final DateTime day = Dates.only(date);
  final Semester? semester = data.semester;

  if (semester != null) {
    if (Dates.between(semester.startDate, day) < 0) {
      return ResolvedDay(
        date: day,
        state: DayState.beforeSemester,
        lessons: const <ResolvedLesson>[],
      );
    }
    if (Dates.between(day, semester.endDate) < 0) {
      return ResolvedDay(
        date: day,
        state: DayState.afterSemester,
        lessons: const <ResolvedLesson>[],
      );
    }
  }

  final List<ResolvedLesson> resolved = <ResolvedLesson>[
    for (final DatedLesson lesson in data.dated)
      if (Dates.sameDay(lesson.date, day)) _resolve(lesson, day),
  ];

  resolved.sort(
    (ResolvedLesson a, ResolvedLesson b) => a.start.compareTo(b.start),
  );

  return ResolvedDay(
    date: day,
    state: _stateFor(day, resolved),
    lessons: List<ResolvedLesson>.unmodifiable(resolved),
    weekNumber: semester == null
        ? null
        : SemesterWeeks.weekNumber(day, semester),
  );
}

/// One portal lesson as the screens see it, on the date the portal put it on.
///
/// The same conversion `resolveDay` does per day, for the places that already
/// have the lesson and do not need the day around it — the absences list, which
/// is lessons from across the semester rather than from one date. Going through
/// here rather than building a [ResolvedLesson] by hand is what lets that list
/// use the same row and the same detail sheet as Today and Week, so a lesson
/// looks and behaves identically wherever a student meets it.
ResolvedLesson resolveLesson(DatedLesson lesson) =>
    _resolve(lesson, Dates.only(lesson.date));

ResolvedLesson _resolve(DatedLesson lesson, DateTime day) => ResolvedLesson(
  key: lesson.slotKey,
  date: day,
  start: lesson.start,
  end: lesson.end,
  subject: lesson.subject,
  courseCode: lesson.courseCode,
  type: lesson.type,
  typeLabel: lesson.typeLabel,
  room: lesson.room,
  teacher: lesson.teacher,
  isShared: lesson.isShared,
  isRecitation: lesson.isRecitation,
  attendance: lesson.attendance,
  source: lesson,
);

DayState _stateFor(DateTime day, List<ResolvedLesson> lessons) {
  if (lessons.isNotEmpty) {
    return DayState.classes;
  }
  final bool isWeekend =
      day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
  return isWeekend ? DayState.weekend : DayState.free;
}
