import 'package:meta/meta.dart';

import 'academic_period.dart';
import 'models/attendance.dart';
import 'models/dated_lesson.dart';
import 'models/semester.dart';

/// Everything needed to resolve any date for one student.
///
/// Repositories hand this over whole, and `resolveDay` is pure over it, so the
/// screens, the home screen widget and the reminder planner all compute from the
/// same input and cannot disagree.
@immutable
final class TimetableData {
  const TimetableData({
    this.semester,
    this.periods = const <AcademicPeriod>[],
    this.dated = const <DatedLesson>[],
    this.attendance = const <CourseAttendance>[],
    this.absenceHours,
    this.absenceLimit,
  });

  static const TimetableData empty = TimetableData();

  /// Null when the portal has not published a semester for this student. The
  /// resolver then shows every lesson it has, because nothing bounds them.
  final Semester? semester;

  /// Exam weeks, worked out from the exams in the timetable itself. Empty
  /// until the portal publishes any, and the app simply says nothing.
  final List<AcademicPeriod> periods;

  /// Every lesson of the semester, each on its own date.
  final List<DatedLesson> dated;

  /// A semester of attendance, one entry per subject.
  final List<CourseAttendance> attendance;

  /// Absence hours used this semester, and the limit past which a student is
  /// barred from exams.
  ///
  /// Both null today: `attendance_summary` counts lessons, not hours, and
  /// nothing in the portal's replies states the limit. Profile falls back to
  /// counting absences in lessons until they arrive — see `docs/portal-api.md`.
  final int? absenceHours;
  final int? absenceLimit;

  /// The university's stated allowance: **46 absences per semester before a
  /// student is barred from exams.**
  ///
  /// Per semester, and the count it is read against is per semester too —
  /// `attendance_summary` covers the active semester and nothing before it, so
  /// the two halves of "30 / 46" are the same span of time. A carried-over
  /// total read against one semester's allowance would be the one way this
  /// number could lie.
  ///
  /// Not invented and not derived — it is the figure the university works to,
  /// which the portal does not publish under any of the eight names the app
  /// reads (`docs/portal-api.md`). Until it does, this is what the count is
  /// shown against, because a student is judged on the ratio and not on the
  /// count: "30" means nothing without it, and the whole point of the card is
  /// to say how close they are.
  ///
  /// [absenceLimit] wins the moment the portal sends one, so the day it starts
  /// publishing a per-student or per-faculty allowance, nothing here changes.
  static const int statedAbsenceLimit = 46;

  /// What the absences are counted against: the portal's limit if it sends
  /// one, and the university's stated [statedAbsenceLimit] if it does not.
  int get effectiveAbsenceLimit => absenceLimit ?? statedAbsenceLimit;

  TimetableData copyWith({
    Semester? semester,
    List<AcademicPeriod>? periods,
    List<DatedLesson>? dated,
    List<CourseAttendance>? attendance,
    int? absenceHours,
    int? absenceLimit,
  }) => TimetableData(
    semester: semester ?? this.semester,
    periods: periods ?? this.periods,
    dated: dated ?? this.dated,
    attendance: attendance ?? this.attendance,
    absenceHours: absenceHours ?? this.absenceHours,
    absenceLimit: absenceLimit ?? this.absenceLimit,
  );

  bool get isEmpty => dated.isEmpty;

  /// The subjects this student is taking, in the order a timetable is printed:
  /// by code.
  List<CourseAttendance> get subjects {
    final List<CourseAttendance> sorted = List<CourseAttendance>.of(attendance);
    sorted.sort(
      (CourseAttendance a, CourseAttendance b) => a.label.compareTo(b.label),
    );
    return List<CourseAttendance>.unmodifiable(sorted);
  }
}
