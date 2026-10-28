import 'models/attendance.dart';
import 'models/dated_lesson.dart';

/// Every lesson the register marked absent, oldest first.
///
/// Profile shows one number — how much has been missed — and the question a
/// student asks next is *which ones*. The register has the answer on every
/// lesson already: the portal sends `attendance.status` per entry, so a missed
/// Tuesday is a date, an hour, a subject and the name of whoever took it.
///
/// A flat list in date order rather than a pile per subject, because the
/// question behind the question is "when did this happen" — a term reads as a
/// sequence, and grouping by subject shuffles the dates into an order nobody
/// can check against their own memory of the week.
///
/// Only [AttendanceStatus.absent] counts: a late arrival is attendance, an
/// excused absence is waived, and an unmarked lesson is one nobody has decided
/// about. Cancelled lessons are left out too — a class that did not happen is
/// not one anybody missed.
List<DatedLesson> absencesInOrder(List<DatedLesson> lessons) {
  final List<DatedLesson> missed = <DatedLesson>[
    for (final DatedLesson lesson in lessons)
      if (!lesson.isCancelled && lesson.status == AttendanceStatus.absent)
        lesson,
  ];
  missed.sort((DatedLesson a, DatedLesson b) {
    final int byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.start.compareTo(b.start);
  });
  return List<DatedLesson>.unmodifiable(missed);
}
