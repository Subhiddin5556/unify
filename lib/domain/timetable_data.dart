import 'package:meta/meta.dart';

import 'academic_period.dart';
import 'models/attendance.dart';
import 'models/dated_lesson.dart';
import 'models/grades.dart';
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
    this.grades = const <CourseGrades>[],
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

  /// The marks, one entry per subject.
  final List<CourseGrades> grades;

  TimetableData copyWith({
    Semester? semester,
    List<AcademicPeriod>? periods,
    List<DatedLesson>? dated,
    List<CourseAttendance>? attendance,
    List<CourseGrades>? grades,
  }) => TimetableData(
    semester: semester ?? this.semester,
    periods: periods ?? this.periods,
    dated: dated ?? this.dated,
    attendance: attendance ?? this.attendance,
    grades: grades ?? this.grades,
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

  /// The marks for one subject, matched on its code when there is one and on
  /// its name when there is not — the two calls spell a subject the same way,
  /// but only the code is reliably identical.
  CourseGrades? gradesFor(CourseAttendance subject) {
    for (final CourseGrades course in grades) {
      final bool sameCode =
          subject.courseCode != null && course.courseCode == subject.courseCode;
      if (sameCode || course.courseName == subject.courseName) {
        return course;
      }
    }
    return null;
  }
}
