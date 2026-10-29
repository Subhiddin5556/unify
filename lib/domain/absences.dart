import 'models/attendance.dart';
import 'models/dated_lesson.dart';

/// Every lesson the register marked absent, **newest first**.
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
/// **Newest at the top**, because the one a student is checking is almost
/// always the one that just happened: an absence they think is wrong, or one
/// they want to see has registered. Oldest-first put that at the bottom of a
/// list that grows all semester, so by December the useful end of it was a
/// scroll away. Within a single day the lessons stay in the order they were
/// taught, which is how anybody remembers a Tuesday.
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
    // Date descending, so the most recent day is first; time ascending inside
    // it, so one day's lessons read in the order they happened.
    final int byDate = b.date.compareTo(a.date);
    return byDate != 0 ? byDate : a.start.compareTo(b.start);
  });
  return List<DatedLesson>.unmodifiable(missed);
}
