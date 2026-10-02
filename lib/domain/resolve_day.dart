import 'dates.dart';
import 'local_time.dart';
import 'models/course.dart';
import 'models/enums.dart';
import 'models/resolved_day.dart';
import 'models/timetable.dart';
import 'timetable_data.dart';
import 'week_parity.dart';

/// Works out what one student sees on one date.
///
/// This is the single source of truth described in readme §7. Every screen, the
/// home screen widget and the reminder planner render what this returns, so they
/// can never disagree about whether a class is happening.
///
/// It is pure: same inputs, same output, no clock, no I/O.
///
/// 1. Outside the semester, or inside a holiday, the day has its own state.
/// 2. Take the weekly lessons for that weekday whose parity and subgroup match.
/// 3. Apply the date's changes — cancelled lessons **stay**, marked; modified
///    ones show their new values and remember the old; extra ones are added.
/// 4. Sort by start time.
ResolvedDay resolveDay({
  required Course course,
  required int subgroup,
  required DateTime date,
  required TimetableData data,
}) {
  final DateTime day = Dates.only(date);
  final Semester? semester = data.semester;

  // 1. Semester bounds and holidays.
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

  for (final Holiday holiday in data.holidays) {
    if (Dates.inRange(day, holiday.startDate, holiday.endDate)) {
      return ResolvedDay(
        date: day,
        state: DayState.holiday,
        holidayName: holiday.name,
        lessons: const <ResolvedLesson>[],
        weekNumber: semester == null
            ? null
            : SemesterWeeks.weekNumber(day, semester),
        oddWeek: semester == null ? null : SemesterWeeks.isOdd(day, semester),
      );
    }
  }

  final bool? oddWeek = semester == null
      ? null
      : SemesterWeeks.isOdd(day, semester);

  // 2. The weekly lessons that apply to this student on this date.
  final List<LessonChange> dayChanges = data.changes
      .where(
        (LessonChange c) =>
            c.courseId == course.id && Dates.sameDay(c.date, day),
      )
      .toList(growable: false);

  final String dateKey = Dates.key(day);
  final List<ResolvedLesson> resolved = <ResolvedLesson>[];

  for (final Lesson lesson in data.lessons) {
    if (lesson.courseId != course.id || lesson.weekday != day.weekday) {
      continue;
    }
    // With no semester nothing anchors parity, so odd/even lessons all show
    // rather than silently vanishing.
    if (oddWeek != null && !lesson.week.runsIn(oddWeek: oddWeek)) {
      continue;
    }
    if (!Subgroup.matches(lesson.subgroup, subgroup)) {
      continue;
    }

    // 3. The change for this lesson, if the admin made one.
    final LessonChange? change = _changeFor(dayChanges, lesson.id);
    resolved.add(_applyChange(lesson, change, day, dateKey));
  }

  // Extra lessons: not in the weekly timetable at all.
  for (final LessonChange change in dayChanges) {
    if (change.kind != ChangeKind.extra) {
      continue;
    }
    if (!Subgroup.matches(change.subgroup, subgroup)) {
      continue;
    }
    resolved.add(_extraLesson(change, day, dateKey));
  }

  // 4. In the order the day happens.
  resolved.sort((ResolvedLesson a, ResolvedLesson b) => a.start.compareTo(b.start));

  return ResolvedDay(
    date: day,
    state: _stateFor(day, resolved),
    lessons: List<ResolvedLesson>.unmodifiable(resolved),
    weekNumber: semester == null ? null : SemesterWeeks.weekNumber(day, semester),
    oddWeek: oddWeek,
  );
}

LessonChange? _changeFor(List<LessonChange> changes, String lessonId) {
  for (final LessonChange change in changes) {
    if (change.lessonId == lessonId && change.kind != ChangeKind.extra) {
      return change;
    }
  }
  return null;
}

/// A weekly lesson, with the admin's override for this date applied.
///
/// The original [lesson] is kept as `source`, which is how the UI can show
/// "204 → 311" without looking anything up.
ResolvedLesson _applyChange(
  Lesson lesson,
  LessonChange? change,
  DateTime day,
  String dateKey,
) {
  final String key = '${lesson.id}@$dateKey';

  if (change == null || change.kind == ChangeKind.cancelled) {
    return ResolvedLesson(
      key: key,
      date: day,
      start: lesson.start,
      end: lesson.end,
      subject: lesson.subject,
      type: lesson.type,
      room: lesson.room,
      building: lesson.building,
      teacher: lesson.teacher,
      notes: lesson.notes,
      subgroup: lesson.subgroup,
      source: lesson,
      change: change,
    );
  }

  // Modified: every new_* field that is set replaces the weekly value.
  return ResolvedLesson(
    key: key,
    date: day,
    start: change.newStart ?? lesson.start,
    end: change.newEnd ?? lesson.end,
    subject: change.newSubject ?? lesson.subject,
    type: change.newType ?? lesson.type,
    room: change.newRoom ?? lesson.room,
    building: change.newBuilding ?? lesson.building,
    teacher: change.newTeacher ?? lesson.teacher,
    notes: lesson.notes,
    subgroup: lesson.subgroup,
    source: lesson,
    change: change,
  );
}

ResolvedLesson _extraLesson(
  LessonChange change,
  DateTime day,
  String dateKey,
) => ResolvedLesson(
  key: '${change.id}@$dateKey',
  date: day,
  start: change.newStart ?? const LocalTime(0, 0),
  end: change.newEnd ?? const LocalTime(0, 0),
  subject: change.newSubject ?? '',
  type: change.newType ?? LessonType.lecture,
  room: change.newRoom,
  building: change.newBuilding,
  teacher: change.newTeacher,
  subgroup: change.subgroup,
  change: change,
);

DayState _stateFor(DateTime day, List<ResolvedLesson> lessons) {
  if (lessons.isNotEmpty) {
    return DayState.classes;
  }
  final bool isWeekend =
      day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
  return isWeekend ? DayState.weekend : DayState.free;
}
