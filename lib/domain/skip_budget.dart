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

/// The teaching days from [from] up to and including [until].
///
/// For the pace: how many days a student still has to spread an allowance
/// over, and how many lessons sit in them.
List<SkippableDay> skippableDaysUntil({
  required TimetableData data,
  required DateTime from,
  required DateTime until,
}) {
  final int span = Dates.between(Dates.only(from), Dates.only(until)) + 1;
  if (span <= 0) {
    return const <SkippableDay>[];
  }
  return skippableDays(data: data, from: from, days: span);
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

/// How fast the allowance can be spent and still last.
///
/// The question behind the calculator is not only "can I miss Thursday" — it
/// is "what can I keep doing". A student with eighteen left and nine teaching
/// weeks ahead is in a different position from one with eighteen left and a
/// fortnight, and the figure that tells them apart is a rate: lessons a day,
/// or one lesson every so many days.
///
/// Worked out over the real timetable to a real date — the midterm the portal
/// published, or the end of the semester it published — not over an average
/// week. Nothing here is a prediction: every day counted is a day the portal
/// has already put lessons on.
@immutable
final class SkipPace {
  const SkipPace({
    required this.until,
    required this.days,
    required this.lessons,
    required this.remaining,
  });

  /// The last date counted, inclusive.
  final DateTime until;

  /// Teaching days between now and [until] — days with lessons on them.
  final int days;

  /// Lessons across those days. What it would cost to miss all of them.
  final int lessons;

  /// The allowance still unspent.
  final double remaining;

  /// Nothing on the timetable between here and the horizon.
  bool get isEmpty => days == 0 || lessons == 0;

  /// The allowance covers every lesson left, so there is nothing to ration.
  bool get coversEverything => remaining >= lessons;

  bool get isSpent => remaining <= 0;

  /// Lessons a day the allowance buys, **rounded down**.
  ///
  /// Down, always: a student acting on "two a day" who was really owed 2.7
  /// finishes the semester inside the limit, and one acting on a rounded-up
  /// three does not.
  int get lessonsPerDay => days == 0 ? 0 : (remaining / days).floor();

  /// When it does not stretch to one a day: one lesson every so many teaching
  /// days. Rounded down — a longer gap is the safe error.
  ///
  /// Only ever read below [isNearlyDaily], where the rate is under one lesson
  /// every two days and this is at least 2.
  int get daysPerLesson => remaining <= 0 ? 0 : (days / remaining).floor();

  /// Whether [lessonsPerDay] is the sentence to say.
  bool get isDaily => lessonsPerDay >= 1;

  /// Between half a lesson and a whole one each day.
  ///
  /// This band needs its own words. 47 absences over 58 teaching days is four
  /// fifths of a lesson a day: "1 lesson a day" would be more than the
  /// allowance buys, and "1 lesson every 2 teaching days" — which is what
  /// flooring says — is barely half of what it does buy. Being told to ration
  /// twice as hard as the arithmetic requires is its own kind of wrong, and
  /// the exact figures are on the line underneath either way.
  bool get isNearlyDaily => !isDaily && days > 0 && remaining * 2 >= days;
}

/// The pace to [until], from the timetable the portal published.
SkipPace skipPace({
  required SkipBudget budget,
  required TimetableData data,
  required DateTime from,
  required DateTime until,
}) {
  final List<SkippableDay> ahead = skippableDaysUntil(
    data: data,
    from: from,
    until: until,
  );
  return SkipPace(
    until: until,
    days: ahead.length,
    lessons: ahead.fold(0, (int sum, SkippableDay day) => sum + day.lessons),
    remaining: budget.remaining,
  );
}
