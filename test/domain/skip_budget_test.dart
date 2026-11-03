import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';

/// The skip calculator's arithmetic.
///
/// Every number on that screen is subtraction over data already on the phone,
/// and the point of these tests is that it stays subtraction: nothing rounded
/// in the student's favour, nothing averaged into a forecast, and no lesson
/// counted that the portal did not publish. A calculator a student uses to
/// decide whether to go in has to be wrong in the safe direction or not at
/// all.
DatedLesson _lesson(
  DateTime date,
  int hour, {
  String subject = 'Culturology',
  String? code = 'SS 201',
  bool cancelled = false,
}) => DatedLesson(
  date: DateTime(date.year, date.month, date.day),
  start: LocalTime(hour, 0),
  end: LocalTime(hour, 50),
  subject: subject,
  courseCode: code,
  isCancelled: cancelled,
);

TimetableData _data(List<DatedLesson> lessons, {int? limit}) => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
  dated: lessons,
  absenceLimit: limit,
);

void main() {
  group('what is left', () {
    test('is the limit minus what the register counted', () {
      const SkipBudget budget = SkipBudget(used: 30, limit: 48);
      expect(budget.remaining, 18);
      expect(budget.isOver, isFalse);
      expect(budget.isSpent, isFalse);
      expect(budget.over, 0);
    });

    test('never goes below zero, however far over they are', () {
      // A negative budget would have the screen offer "−3 left", which is not
      // a sentence anybody can act on. How far over they are is its own
      // figure, and its own sentence.
      const SkipBudget budget = SkipBudget(used: 51, limit: 48);
      expect(budget.remaining, 0);
      expect(budget.over, 3);
      expect(budget.isOver, isTrue);
      expect(budget.isSpent, isTrue);
    });

    test('exactly at the limit is spent, but not over it', () {
      const SkipBudget budget = SkipBudget(used: 48, limit: 48);
      expect(budget.isSpent, isTrue);
      expect(budget.isOver, isFalse);
      expect(budget.over, 0);
    });

    test('carries the zones the card colours by', () {
      expect(
        const SkipBudget(used: 10, limit: 48).standing,
        AbsenceStanding.safe,
      );
      expect(
        const SkipBudget(used: 30, limit: 48).standing,
        AbsenceStanding.warning,
      );
      expect(
        const SkipBudget(used: 40, limit: 48).standing,
        AbsenceStanding.critical,
      );
    });

    test('plus is what the calculator is asking', () {
      const SkipBudget budget = SkipBudget(used: 30, limit: 48);
      expect(budget.plus(6).used, 36);
      expect(budget.plus(6).limit, 48);
      expect(budget.used, 30, reason: 'the original is untouched');
    });
  });

  group('the days ahead', () {
    final DateTime monday = DateTime(2026, 10, 5, 7);

    test('are the teaching days, with what each one costs', () {
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[
          _lesson(monday, 8),
          _lesson(monday, 9),
          _lesson(monday.add(const Duration(days: 1)), 10),
        ]),
        from: monday,
      );

      expect(days.length, 2);
      expect(days.first.date, DateTime(2026, 10, 5));
      expect(days.first.cost, 2);
      expect(days[1].cost, 1);
    });

    test('leave out a day with nothing on it', () {
      // A free Wednesday and a Sunday are both "nothing to skip", and a row
      // whose cost is zero is a row a student has to read to learn nothing.
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[
          _lesson(monday, 8),
          _lesson(monday.add(const Duration(days: 3)), 8),
        ]),
        from: monday,
      );

      expect(days.length, 2);
      expect(days[1].date, DateTime(2026, 10, 8));
    });

    test('do not count a cancelled lesson', () {
      // A class that is not happening is not one anybody can miss, which is
      // the same rule the register and the reminders already follow.
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[
          _lesson(monday, 8),
          _lesson(monday, 9, cancelled: true),
        ]),
        from: monday,
      );

      expect(days.single.cost, 1);
    });

    test('drop a lesson that has already started today', () {
      // Opened at 09:30, the 08:30 is not a decision anybody still has. Later
      // days are untouched: `from` is a moment for today and a date for the
      // rest.
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[
          _lesson(monday, 8),
          _lesson(monday, 11),
          _lesson(monday.add(const Duration(days: 1)), 8),
        ]),
        from: DateTime(2026, 10, 5, 9, 30),
      );

      expect(days.first.date, DateTime(2026, 10, 5));
      expect(days.first.cost, 1, reason: 'only the 11:00 is still ahead');
      expect(days[1].cost, 1);
    });

    test('are empty once today has nothing left', () {
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[_lesson(monday, 8)]),
        from: DateTime(2026, 10, 5, 18),
      );
      expect(days, isEmpty);
    });

    test('stop at the end of the window', () {
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[
          for (int i = 0; i < 20; i++)
            _lesson(monday.add(Duration(days: i)), 8),
        ]),
        from: monday,
        days: 5,
      );
      expect(days.length, 5);
    });

    test('name what would be missed, in the order it is taught', () {
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[
          _lesson(monday, 10, subject: 'Calculus', code: 'MATH 101'),
          _lesson(monday, 8),
        ]),
        from: monday,
      );
      expect(days.single.subjects, <String>['SS 201', 'MATH 101']);
    });

    test('and name each of them once', () {
      // A Tuesday with two Linear Algebra lessons reads "MATH 203 · ENG 201".
      // The row already says how many lessons there are, and repeating a code
      // to say it again pushed the third subject off the end of the line.
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[
          _lesson(monday, 8, subject: 'Calculus', code: 'MATH 101'),
          _lesson(monday, 9, subject: 'Calculus', code: 'MATH 101'),
          _lesson(monday, 10),
        ]),
        from: monday,
      );
      expect(days.single.subjects, <String>['MATH 101', 'SS 201']);
      expect(days.single.cost, 3, reason: 'the count is still every lesson');
    });

    test('are empty outside the semester', () {
      final List<SkippableDay> days = skippableDays(
        data: _data(<DatedLesson>[_lesson(monday, 8)]),
        from: DateTime(2027, 2),
      );
      expect(days, isEmpty);
    });
  });

  group('how many whole days it buys', () {
    final DateTime monday = DateTime(2026, 10, 5, 7);

    List<SkippableDay> threeDays() => skippableDays(
      data: _data(<DatedLesson>[
        // 3 lessons, then 2, then 4.
        for (int hour in <int>[8, 9, 10]) _lesson(monday, hour),
        for (int hour in <int>[8, 9])
          _lesson(monday.add(const Duration(days: 1)), hour),
        for (int hour in <int>[8, 9, 10, 11])
          _lesson(monday.add(const Duration(days: 2)), hour),
      ]),
      from: monday,
    );

    test('walks the real days rather than dividing by an average', () {
      // 6 left covers the 3 and the 2, and not the 4 — which an average of
      // three lessons a day would have called two days as well, by luck. The
      // third day is the one that shows the difference.
      expect(
        affordableDays(const SkipBudget(used: 42, limit: 48), threeDays()),
        2,
      );
      expect(
        affordableDays(const SkipBudget(used: 39, limit: 48), threeDays()),
        3,
      );
    });

    test('does not round a part-day up', () {
      // 4 left pays for the 3 but not the 2 that follows it. Half a day off
      // is not a day off, and rounding up is how a student ends up one over
      // on the strength of this screen.
      expect(
        affordableDays(const SkipBudget(used: 44, limit: 48), threeDays()),
        1,
      );
    });

    test('is none when there is nothing left', () {
      expect(
        affordableDays(const SkipBudget(used: 48, limit: 48), threeDays()),
        0,
      );
      expect(
        affordableDays(const SkipBudget(used: 60, limit: 48), threeDays()),
        0,
      );
    });

    test('is none when there are no days ahead', () {
      expect(
        affordableDays(
          const SkipBudget(used: 0, limit: 48),
          const <SkippableDay>[],
        ),
        0,
      );
    });
  });

  group('the limit itself', () {
    test('is the university\'s own number, not one the app worked out', () {
      // Pinned here and nowhere else. The portal publishes no allowance under
      // any spelling — re-measured 31 October 2026 — so this is the figure a
      // student is judged on, and the one thing on the attendance card that
      // did not come down the wire. Change it in `env/portal.json`; this test
      // is what says the default moved with it.
      expect(TimetableData.statedAbsenceLimit, 48);
    });

    test('gives way to the portal the moment it sends one', () {
      final TimetableData stated = _data(const <DatedLesson>[]);
      expect(stated.effectiveAbsenceLimit, 48);
      expect(stated.absenceLimitIsFromPortal, isFalse);

      final TimetableData sent = _data(const <DatedLesson>[], limit: 36);
      expect(sent.effectiveAbsenceLimit, 36);
      expect(sent.absenceLimitIsFromPortal, isTrue);
    });
  });

  group('the pace that makes it last', () {
    /// Four weeks of Mondays and Tuesdays, two lessons each.
    List<DatedLesson> fortnightly() => <DatedLesson>[
      for (int week = 0; week < 4; week++)
        for (final int day in <int>[5, 6])
          for (final int hour in <int>[8, 9])
            _lesson(DateTime(2026, 10, day + week * 7), hour),
    ];

    SkipPace pace({required double used, int limit = 48, DateTime? until}) =>
        skipPace(
          budget: SkipBudget(used: used, limit: limit),
          data: _data(fortnightly()),
          from: DateTime(2026, 10, 5, 7),
          until: until ?? DateTime(2026, 10, 27),
        );

    test('counts the teaching days and the lessons in them', () {
      final SkipPace ahead = pace(used: 30);
      // Eight teaching days, two lessons apiece.
      expect(ahead.days, 8);
      expect(ahead.lessons, 16);
      expect(ahead.remaining, 18);
    });

    test('a rate per day is rounded down, never up', () {
      // 18 left over 8 days is 2.25 a day. A student acting on "two a day"
      // finishes inside the limit; one acting on a rounded-up three does not.
      final SkipPace ahead = pace(used: 30);
      expect(ahead.isDaily, isTrue);
      expect(ahead.lessonsPerDay, 2);
    });

    test('and under one a day it becomes a gap between days', () {
      // 1 left over 8 days is one lesson in the whole window.
      final SkipPace ahead = pace(used: 47);
      expect(ahead.isDaily, isFalse);
      expect(ahead.isNearlyDaily, isFalse);
      expect(ahead.daysPerLesson, 8);
    });

    test('between half a lesson and a whole one gets its own words', () {
      // 7 left over 8 days is seven eighths of a lesson a day. "1 a day" is
      // more than that buys; "1 every 2 days" is barely half of it. Flooring
      // to two was telling a student to ration twice as hard as the
      // arithmetic asks, which is its own kind of wrong.
      final SkipPace tight = pace(used: 41);
      expect(tight.isDaily, isFalse);
      expect(tight.isNearlyDaily, isTrue);
    });

    test('and under half a lesson a day is a gap of two days or more', () {
      // 4 left over 8 days is exactly half, which still counts as nearly
      // daily; 3 over 8 is not, and floors to one lesson every two days.
      expect(pace(used: 44).isNearlyDaily, isTrue);

      final SkipPace sparse = pace(used: 45);
      expect(sparse.isNearlyDaily, isFalse);
      expect(sparse.daysPerLesson, greaterThanOrEqualTo(2));
    });

    test('an allowance bigger than what is left is not a rate', () {
      final SkipPace ahead = pace(used: 0, limit: 5000);
      expect(ahead.coversEverything, isTrue);
    });

    test('nothing left is nothing left, at any horizon', () {
      final SkipPace ahead = pace(used: 48);
      expect(ahead.isSpent, isTrue);
      expect(ahead.lessonsPerDay, 0);
      expect(ahead.daysPerLesson, 0);
    });

    test('a horizon with no teaching days in it says so', () {
      // The weekend before term, or a midterm that starts tomorrow.
      final SkipPace ahead = pace(used: 10, until: DateTime(2026, 10, 4));
      expect(ahead.isEmpty, isTrue);
    });

    test('a shorter horizon is a tighter pace', () {
      // The same allowance to the midterm rather than to December.
      final SkipPace toMidterm = pace(used: 30, until: DateTime(2026, 10, 13));
      final SkipPace toEnd = pace(used: 30);
      expect(toMidterm.days, lessThan(toEnd.days));
      expect(toMidterm.lessonsPerDay, greaterThan(toEnd.lessonsPerDay));
    });
  });
}
