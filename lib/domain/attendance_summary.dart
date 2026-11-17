import 'package:meta/meta.dart';

import 'models/attendance.dart';
import 'models/dated_lesson.dart';
import 'models/resolved_day.dart';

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

/// The portal's own rows, with a counted row added for every subject it left
/// out.
///
/// A subject that is on the timetable but missing from `attendance_summary`
/// still has to appear on the Courses screen, so its counts are worked out
/// from the lessons themselves. The portal's own summary wins wherever it
/// exists — it can see lessons outside the window the app was given.
///
/// In the domain rather than in the parser because it is wanted twice: once
/// over the reply, and once over the timetable the sync actually ended up
/// with, which is no longer the same list. See `PortalRepository`.
List<CourseAttendance> withDerivedSubjects(
  List<CourseAttendance> summary,
  List<DatedLesson> lessons,
) => <CourseAttendance>[
  ...summary,
  for (final CourseAttendance derived in summariseAttendance(lessons))
    // Matched on the code, or on the name when either side has none — see
    // [sameSubject]. Comparing the printed label instead counted a subject
    // twice whenever the two replies spelled it differently, and every
    // absence in it with it.
    if (!summary.any((CourseAttendance known) => sameSubject(known, derived)))
      derived,
];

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

/// What the headline figure is made of: absences per subject, worst first.
///
/// The number on Profile is one sum, and the question straight after it is
/// *where* — four in one subject is a different semester from one in each of
/// four. The portal already sends the breakdown; this is it, ordered so the
/// subject a student needs to do something about is the first row.
///
/// **The same rows the figure is summed from**, by the rule in
/// [overallAttendance]: the portal's own where it sent any, the app's count
/// off the timetable where it sent none. Mixing the two would list subjects
/// adding up to more than the figure above them, which is the one thing a
/// breakdown must never do.
///
/// Subjects with nothing missed are left out. A list of eight subjects with
/// "0" against six of them buries the two that matter, and "nothing missed in
/// Biology" is not news a student is looking for here.
List<CourseAttendance> absencesBySubject(List<CourseAttendance> subjects) {
  final List<CourseAttendance> official = <CourseAttendance>[
    for (final CourseAttendance subject in subjects)
      if (subject.fromPortal) subject,
  ];
  final List<CourseAttendance> counted = official.isEmpty ? subjects : official;

  final List<CourseAttendance> missed = <CourseAttendance>[
    for (final CourseAttendance subject in counted)
      if (subject.absences > 0) subject,
  ];
  missed.sort((CourseAttendance a, CourseAttendance b) {
    final int byAbsences = b.absences.compareTo(a.absences);
    // Alphabetical inside a tie, so the order never shuffles between syncs.
    return byAbsences != 0 ? byAbsences : a.label.compareTo(b.label);
  });
  return List<CourseAttendance>.unmodifiable(missed);
}

/// What the register says about one day, once it is over.
///
/// Today's own lessons, counted. The ticks are already down the right of the
/// timeline, and counting them off a list is work the screen can do: "3 of 3
/// marked present" is the sentence a student wants at the end of a day, and
/// "1 of 3 missed" is the one they need.
@immutable
final class DayRegister {
  const DayRegister({
    required this.present,
    required this.absent,
    required this.late,
    required this.excused,
    required this.total,
  });

  final int present;
  final int absent;
  final int late;
  final int excused;

  /// Every lesson of the day that was not cancelled.
  final int total;

  /// Lessons with a decision recorded against them.
  int get marked => present + absent + late + excused;

  /// Lessons the student was counted at. Late included: they were there.
  int get attended => present + late;

  /// Nothing has been filled in. Most of a day looks like this until the
  /// teachers get to it, which is why it is a state and not a zero.
  bool get isUnmarked => marked == 0;

  /// The one fact worth leading with.
  bool get hasMissed => absent > 0;
}

/// Counts [day]'s lessons. Cancelled ones are not anybody's to attend.
DayRegister registerFor(ResolvedDay day) {
  int present = 0;
  int absent = 0;
  int late = 0;
  int excused = 0;
  for (final ResolvedLesson lesson in day.active) {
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
        break;
    }
  }
  return DayRegister(
    present: present,
    absent: absent,
    late: late,
    excused: excused,
    total: day.active.length,
  );
}
