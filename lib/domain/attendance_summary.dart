import 'models/attendance.dart';
import 'models/dated_lesson.dart';

/// Counts a semester of lessons into one entry per subject.
///
/// The portal sends its own summary and it is preferred wherever it exists —
/// it can see things the app was not given. This is for the subjects it leaves
/// out, counted from the register the app does have.
List<CourseAttendance> summariseAttendance(List<DatedLesson> lessons) {
  final Map<String, List<DatedLesson>> bySubject =
      <String, List<DatedLesson>>{};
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

/// Whether two subject rows are the same subject.
///
/// The portal names a subject twice — once in `entries[].course` and once in
/// `attendance_summary[].course_name` — and the two do not always agree. A
/// subject that carries a code on the timetable can arrive in the summary
/// under its name alone, `CS 107` is sometimes `CS-107`, and a stray double
/// space happens in any hand-typed catalogue.
///
/// Comparing the whole label, as this used to, read those as two different
/// subjects: the portal's own figures were kept *and* the same lessons were
/// counted again beside them, which doubled that subject's absences on
/// Profile. A student was shown more missed hours than they had.
///
/// So: the code decides it when both sides have one, and the name decides it
/// otherwise — spacing, punctuation and case ignored either way.
bool sameSubject(CourseAttendance a, CourseAttendance b) {
  final String? codeA = _squashed(a.courseCode);
  final String? codeB = _squashed(b.courseCode);
  if (codeA != null && codeB != null) {
    return codeA == codeB;
  }
  return _squashed(a.courseName) == _squashed(b.courseName);
}

/// Case-folded, with everything that is not a letter or a digit removed, so
/// `CS 107`, `cs-107` and `CS107` are one code and not three.
String? _squashed(String? value) {
  if (value == null) {
    return null;
  }
  // Cyrillic is kept as well as Latin: half the catalogue is typed in
  // Russian, and a subject called only 'Биология' must not squash to nothing.
  final String squashed = value.toLowerCase().replaceAll(
    RegExp(r'[^a-z0-9\u0400-\u04ff]'),
    '',
  );
  return squashed.isEmpty ? null : squashed;
}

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
    // Counted here, off the timetable, rather than sent by the portal.
    fromPortal: false,
  );
}

/// Every subject added together.
///
/// A student wants the one number as well as the eight: "am I all right" is a
/// different question from "am I all right in Genetics". Summed from the
/// per-subject counts rather than from the lessons, so it agrees with the cards
/// above it even when the portal's own summary disagrees with the timetable.
///
/// **Only the portal's own rows are added up**, whenever there are any. A
/// subject the portal left out of `attendance_summary` is still counted off
/// the timetable and still shown — a subject somebody is enrolled in does not
/// disappear — but adding it here would make the figure on Profile say more
/// than the one on the portal's web profile, and the whole point of that
/// figure is that the two agree. With no portal rows at all there is nothing
/// to agree with, so everything counts.
CourseAttendance overallAttendance(List<CourseAttendance> subjects) {
  final List<CourseAttendance> official = <CourseAttendance>[
    for (final CourseAttendance subject in subjects)
      if (subject.fromPortal) subject,
  ];
  return _sum(official.isEmpty ? subjects : official);
}

CourseAttendance _sum(List<CourseAttendance> subjects) {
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
