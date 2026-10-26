import 'package:meta/meta.dart';

import 'models/attendance.dart';
import 'models/dated_lesson.dart';

/// Every lesson a student was marked away from, gathered by subject.
///
/// Profile shows one number — how much of the allowance is gone — and a
/// student looking at it asks the obvious next question, which is *which
/// ones*. The register has the answer on every lesson already: the portal
/// sends `attendance.status` per entry, so a missed Tuesday in Culturology is
/// a date, a time and the name of whoever took the class.
///
/// Pure over the timetable, like everything else in here. Cancelled lessons
/// are left out — a class that did not happen is not one anybody missed.
@immutable
final class SubjectAbsences {
  const SubjectAbsences({
    required this.courseCode,
    required this.courseName,
    required this.lessons,
  });

  /// `SS 201`, or null when the portal gave only a name.
  final String? courseCode;
  final String courseName;

  /// The lessons themselves, soonest first, so the most recent miss is at the
  /// bottom where the eye lands after reading the list.
  final List<DatedLesson> lessons;

  int get count => lessons.length;

  String get label =>
      courseCode == null ? courseName : '$courseCode $courseName';

  /// Whoever took most of these — the portal names a teacher per lesson, and
  /// for one subject it is nearly always the same person.
  String? get teacher {
    final Map<String, int> byName = <String, int>{};
    for (final DatedLesson lesson in lessons) {
      final String name = (lesson.teacher ?? '').trim();
      if (name.isNotEmpty) {
        byName[name] = (byName[name] ?? 0) + 1;
      }
    }
    if (byName.isEmpty) {
      return null;
    }
    return byName.entries
        .reduce((MapEntry<String, int> a, MapEntry<String, int> b) =>
            b.value > a.value ? b : a)
        .key;
  }
}

/// The subjects a student has missed something in, worst first.
///
/// Only lessons the register marks [AttendanceStatus.absent]: a late arrival
/// is attendance and an excused one is waived, so neither belongs on a list
/// headed by the number a student can be barred over. Ties are broken by
/// subject so the order is stable between syncs.
List<SubjectAbsences> absencesBySubject(List<DatedLesson> lessons) {
  final Map<String, List<DatedLesson>> bySubject = <String, List<DatedLesson>>{};
  for (final DatedLesson lesson in lessons) {
    if (lesson.isCancelled || lesson.status != AttendanceStatus.absent) {
      continue;
    }
    final String key = lesson.courseCode ?? lesson.subject;
    bySubject.putIfAbsent(key, () => <DatedLesson>[]).add(lesson);
  }

  final List<SubjectAbsences> subjects = <SubjectAbsences>[
    for (final List<DatedLesson> group in bySubject.values)
      SubjectAbsences(
        courseCode: group.first.courseCode,
        courseName: group.first.subject,
        lessons: List<DatedLesson>.unmodifiable(
          group..sort(_byDateThenTime),
        ),
      ),
  ];

  subjects.sort((SubjectAbsences a, SubjectAbsences b) {
    final int byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : a.label.compareTo(b.label);
  });
  return List<SubjectAbsences>.unmodifiable(subjects);
}

/// How many lessons are on that list altogether.
int countedAbsences(List<SubjectAbsences> subjects) {
  int total = 0;
  for (final SubjectAbsences subject in subjects) {
    total += subject.count;
  }
  return total;
}

int _byDateThenTime(DatedLesson a, DatedLesson b) {
  final int byDate = a.date.compareTo(b.date);
  return byDate != 0 ? byDate : a.start.compareTo(b.start);
}
