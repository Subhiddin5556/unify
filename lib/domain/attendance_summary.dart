import 'models/attendance.dart';
import 'models/dated_lesson.dart';

/// Counts a semester of lessons into one entry per subject.
///
/// The portal sends its own summary and it is preferred wherever it exists —
/// it can see things the app was not given. This is for the subjects it leaves
/// out, and for demo mode, where the register and the summary have to agree
/// because they are generated from the same lessons.
List<CourseAttendance> summariseAttendance(List<DatedLesson> lessons) {
  final Map<String, List<DatedLesson>> bySubject = <String, List<DatedLesson>>{};
  for (final DatedLesson lesson in lessons) {
    if (lesson.isCancelled) {
      continue;
    }
    bySubject
        .putIfAbsent(subjectLabelOf(lesson), () => <DatedLesson>[])
        .add(lesson);
  }

  final List<CourseAttendance> summary = <CourseAttendance>[
    for (final List<DatedLesson> group in bySubject.values) _count(group),
  ];
  summary.sort(
    (CourseAttendance a, CourseAttendance b) => a.label.compareTo(b.label),
  );
  return List<CourseAttendance>.unmodifiable(summary);
}

/// How a lesson and an attendance row name the same subject.
String subjectLabelOf(DatedLesson lesson) => lesson.courseCode == null
    ? lesson.subject
    : '${lesson.courseCode} ${lesson.subject}';

CourseAttendance _count(List<DatedLesson> group) {
  int present = 0;
  int absent = 0;
  int late = 0;
  int excused = 0;
  int notMarked = 0;
  for (final DatedLesson lesson in group) {
    switch (lesson.status) {
      case AttendanceStatus.present:
        present++;
      case AttendanceStatus.absent:
        absent++;
      case AttendanceStatus.late:
        late++;
      case AttendanceStatus.excused:
        excused++;
      case AttendanceStatus.notMarked:
        notMarked++;
    }
  }
  return CourseAttendance(
    courseCode: group.first.courseCode,
    courseName: group.first.subject,
    present: present,
    absent: absent,
    late: late,
    excused: excused,
    notMarked: notMarked,
    total: group.length,
  );
}

/// Every subject added together.
///
/// A student wants the one number as well as the eight: "am I all right" is a
/// different question from "am I all right in Genetics". Summed from the
/// per-subject counts rather than from the lessons, so it agrees with the cards
/// above it even when the portal's own summary disagrees with the timetable.
CourseAttendance overallAttendance(List<CourseAttendance> subjects) {
  int present = 0;
  int absent = 0;
  int late = 0;
  int excused = 0;
  int notMarked = 0;
  int total = 0;
  for (final CourseAttendance subject in subjects) {
    present += subject.present;
    absent += subject.absent;
    late += subject.late;
    excused += subject.excused;
    notMarked += subject.notMarked;
    total += subject.total;
  }
  return CourseAttendance(
    courseCode: null,
    courseName: '',
    present: present,
    absent: absent,
    late: late,
    excused: excused,
    notMarked: notMarked,
    total: total,
  );
}
