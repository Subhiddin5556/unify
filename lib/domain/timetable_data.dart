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
  /// counting absences in lessons, against [statedAbsenceLimit], until they
  /// arrive — see `docs/portal-api.md`.
  final int? absenceHours;
  final int? absenceLimit;

  /// The university's stated allowance: **48 absences per semester before a
  /// student is barred from exams**, unless the build says otherwise.
  ///
  /// Per semester, and the count it is read against is per semester too —
  /// `attendance_summary` covers the active semester and nothing before it, so
  /// the two halves of "30 / 48" are the same span of time. A carried-over
  /// total read against one semester's allowance would be the one way this
  /// number could lie.
  ///
  /// Not invented and not derived — it is the figure the university works to,
  /// which the portal does not publish under any of the names the app reads.
  /// Re-measured against the live portal on 31 October 2026: `login/`,
  /// `profile/`, `schedule/` and `photo/` are the only calls that exist, and
  /// none of the three returning JSON carries a limit under any spelling
  /// (`docs/portal-api.md`). Until one does, this is what the count is shown
  /// against, because a student is judged on the ratio and not on the count:
  /// "30" means nothing without it, and the whole point of the card is to say
  /// how close they are.
  ///
  /// **A `--dart-define`, not a literal.** It is the university's number
  /// rather than the app's, so when the university changes it the fix is a
  /// line in `env/portal.json` and a rebuild, not a patch to the domain.
  /// `int.fromEnvironment` keeps that out of `UnifyConfig`, which nothing in
  /// `lib/domain/` may import.
  ///
  /// ```json
  /// { "UNIFY_ABSENCE_LIMIT": "48" }
  /// ```
  ///
  /// [absenceLimit] still wins outright whenever the portal sends one, so the
  /// day it starts publishing a per-student or per-faculty allowance, nothing
  /// here is consulted at all.
  static const int statedAbsenceLimit = int.fromEnvironment(
    'UNIFY_ABSENCE_LIMIT',
    defaultValue: 48,
  );

  /// What the absences are counted against: the portal's limit if it sends
  /// one, and the university's stated [statedAbsenceLimit] if it does not.
  int get effectiveAbsenceLimit => absenceLimit ?? statedAbsenceLimit;

  /// Whether [effectiveAbsenceLimit] is the portal's own number.
  ///
  /// The card says which it is in a footnote, because the two are not equally
  /// trustworthy and a student reading "48" deserves to know whether that is
  /// their registry's figure or the university's general one.
  bool get absenceLimitIsFromPortal => absenceLimit != null;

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
