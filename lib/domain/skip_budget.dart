import 'package:meta/meta.dart';

import 'dates.dart';
import 'models/attendance.dart';
import 'models/resolved_day.dart';
import 'resolve_day.dart';
import 'timetable_data.dart';

/// How much of the allowance is left, and what it buys.
///
/// The attendance card answers "how much have I missed" — a number a student
/// reads and then has to do arithmetic on. This answers the question they were
/// actually asking: **how many more can I miss, and does that cover Thursday.**
///
/// Pure, and deliberately so. Every figure here is subtraction over the
/// portal's own register and the portal's own timetable; nothing is predicted,
/// nothing is averaged into a forecast, and no lesson is counted that is not
/// in the semester the portal published. A calculator that guessed would be
/// worse than no calculator, because the one thing a student would use it for
/// is deciding whether to go in.
@immutable
final class SkipBudget {
  const SkipBudget({required this.used, required this.limit});

  /// Absences already counted against them — the portal's own figure where it
  /// gives one, otherwise the register counted up.
  final double used;

  /// What they are counted against. [TimetableData.effectiveAbsenceLimit].
  final int limit;

  /// How many more lessons can be missed before the limit is reached.
  ///
  /// Never negative: someone already over it has nothing left, and a negative
  /// budget would invite the screen to say "−3 left". How far over they are is
  /// [over], which is a different sentence.
  double get remaining => used >= limit ? 0 : limit - used;

  /// How far past the limit they already are, or zero.
  double get over => used > limit ? used - limit : 0;

  bool get isOver => used > limit;

  /// Nothing left, whether they are exactly at the limit or past it.
  bool get isSpent => remaining <= 0;

  AbsenceStanding get standing => AbsenceStanding.of(used, limit);

  /// Where one more set of absences would put them.
  SkipBudget plus(double lessons) =>
      SkipBudget(used: used + lessons, limit: limit);
}

/// One day a student could decide not to go in, and what it would cost.
@immutable
final class SkippableDay {
  const SkippableDay({
    required this.date,
    required this.lessons,
    required this.subjects,
  });

  final DateTime date;

  /// How many lessons are on that day — which is what missing it costs, since
  /// a portal lesson is one academic hour (`docs/portal-api.md`).
  final int lessons;

  /// What would be missed, in the order it is first taught, for the subtitle
  /// on the row. Codes where the portal gave one, names where it did not.
  ///
  /// **Each subject once.** A Tuesday with two Linear Algebra lessons reads
  /// "MATH 203 · ENG 201", not "MATH 203 · MATH 203 · ENG 201" — the row
  /// already says how many lessons there are, and repeating a code to make
  /// the count visible twice only pushed the third subject off the end of the
  /// line.
  final List<String> subjects;

  int get cost => lessons;
}

/// The next [days] teaching days from [from], with what each one would cost.
///
/// **Only days that have lessons.** A free Wednesday and a Sunday are both
/// "nothing to skip", and listing them would pad the screen with rows whose
/// cost is zero. Cancelled lessons are left out of the count for the same
/// reason they are left out of everywhere else: a class that is not happening
/// is not one anybody can miss.
///
/// Today is included when it still has lessons to come — [from] is a moment,
/// not a date, so a morning spent deciding whether to go in is exactly when
/// this gets opened — and a lesson that has already started is not offered,
/// because that decision has been made.
///
/// Outside the semester this is empty, and the screen says so rather than
/// counting lessons that are not on any timetable.
List<SkippableDay> skippableDays({
  required TimetableData data,
  required DateTime from,
  int days = 14,
}) {
  final DateTime today = Dates.only(from);
  final List<SkippableDay> upcoming = <SkippableDay>[];

  for (int offset = 0; offset < days; offset++) {
    final DateTime date = Dates.addDays(today, offset);
    final ResolvedDay day = resolveDay(date: date, data: data);
    if (day.state != DayState.classes) {
      continue;
    }

    final List<ResolvedLesson> ahead = <ResolvedLesson>[
      for (final ResolvedLesson lesson in day.active)
        // On any day but today this is every lesson; on today it is the ones
        // that have not started.
        if (offset > 0 || lesson.isUpcoming(from)) lesson,
    ];
    if (ahead.isEmpty) {
      continue;
    }

    upcoming.add(
      SkippableDay(
        date: date,
        lessons: ahead.length,
        subjects: <String>[
          ...<String>{
            for (final ResolvedLesson lesson in ahead)
              lesson.courseCode ?? lesson.subject,
          },
        ],
      ),
    );
  }

  return List<SkippableDay>.unmodifiable(upcoming);
}

/// How many whole days the remaining allowance covers, from the days ahead.
///
/// Counted off the real timetable rather than divided by an average: it walks
/// [days] in order and stops at the last one the budget still pays for in
/// full. "About four days" from an average of 3.4 lessons is a number that
/// cannot be checked against anything; "the next three days, and not the
/// Thursday after" is the same question answered with the student's own week.
///
/// A day that the budget covers only partly does not count — half a day off is
/// not a day off, and rounding it up is how a student ends up one absence over
/// on the strength of this screen.
int affordableDays(SkipBudget budget, List<SkippableDay> days) {
  double left = budget.remaining;
  int count = 0;
  for (final SkippableDay day in days) {
    if (day.cost > left) {
      break;
    }
    left -= day.cost;
    count++;
  }
  return count;
}
