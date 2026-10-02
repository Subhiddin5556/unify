import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/dates.dart';
import 'package:unify/domain/models/course.dart';
import 'package:unify/domain/week_parity.dart';

/// A semester starting Wednesday 2 September 2026, so week 1 is the
/// Monday–Sunday week that *contains* it: 31 Aug – 6 Sep.
Semester semester({bool week1IsOdd = true}) => Semester(
  id: 's1',
  name: 'Autumn 2026',
  startDate: DateTime(2026, 9, 2),
  endDate: DateTime(2026, 12, 20),
  week1IsOdd: week1IsOdd,
);

void main() {
  group('weekNumber', () {
    test('week 1 is the week containing the semester start', () {
      // The Monday before the start is still week 1.
      expect(SemesterWeeks.weekNumber(DateTime(2026, 8, 31), semester()), 1);
      expect(SemesterWeeks.weekNumber(DateTime(2026, 9, 2), semester()), 1);
      // Sunday closes week 1; Monday opens week 2.
      expect(SemesterWeeks.weekNumber(DateTime(2026, 9, 6), semester()), 1);
      expect(SemesterWeeks.weekNumber(DateTime(2026, 9, 7), semester()), 2);
      expect(SemesterWeeks.weekNumber(DateTime(2026, 9, 14), semester()), 3);
    });

    test('counts backwards before the semester', () {
      expect(SemesterWeeks.weekNumber(DateTime(2026, 8, 30), semester()), 0);
      expect(SemesterWeeks.weekNumber(DateTime(2026, 8, 24), semester()), 0);
      expect(SemesterWeeks.weekNumber(DateTime(2026, 8, 23), semester()), -1);
    });

    test('a long semester keeps counting correctly', () {
      // 15 weeks after week 1 starts.
      expect(SemesterWeeks.weekNumber(DateTime(2026, 12, 14), semester()), 16);
    });
  });

  group('isOdd', () {
    test('weeks 1, 3, 5 are odd by default', () {
      expect(SemesterWeeks.isOdd(DateTime(2026, 9, 2), semester()), isTrue);
      expect(SemesterWeeks.isOdd(DateTime(2026, 9, 7), semester()), isFalse);
      expect(SemesterWeeks.isOdd(DateTime(2026, 9, 14), semester()), isTrue);
      expect(SemesterWeeks.isOdd(DateTime(2026, 9, 21), semester()), isFalse);
    });

    test('week1IsOdd flips the whole semester', () {
      final Semester flipped = semester(week1IsOdd: false);
      expect(SemesterWeeks.isOdd(DateTime(2026, 9, 2), flipped), isFalse);
      expect(SemesterWeeks.isOdd(DateTime(2026, 9, 7), flipped), isTrue);
      expect(SemesterWeeks.isOdd(DateTime(2026, 9, 14), flipped), isFalse);
    });

    test('parity holds across a whole month', () {
      // Every Monday alternates, with no drift.
      final List<bool> mondays = <DateTime>[
        DateTime(2026, 9, 7),
        DateTime(2026, 9, 14),
        DateTime(2026, 9, 21),
        DateTime(2026, 9, 28),
        DateTime(2026, 10, 5),
      ].map((DateTime d) => SemesterWeeks.isOdd(d, semester())).toList();
      expect(mondays, <bool>[false, true, false, true, false]);
    });
  });

  group('Dates.between is DST-safe', () {
    test('a week is always exactly seven days', () {
      // These straddle the usual European and US clock changes. In a zone with
      // DST, naive DateTime subtraction returns 6 days 23 h here, which would
      // shift a student's odd/even week for half the semester.
      final List<DateTime> starts = <DateTime>[
        DateTime(2026, 3, 25), // Before the spring change.
        DateTime(2026, 10, 21), // Before the autumn change.
        DateTime(2026, 11),
        DateTime(2026, 3, 8),
      ];
      for (final DateTime start in starts) {
        expect(
          Dates.between(start, Dates.addDays(start, 7)),
          7,
          reason: 'week starting $start',
        );
      }
    });

    test('startOfWeek lands on Monday whatever the day', () {
      for (int offset = 0; offset < 14; offset++) {
        final DateTime date = DateTime(2026, 3, 22 + offset);
        expect(Dates.startOfWeek(date).weekday, DateTime.monday);
        // And never moves a date into a different week.
        expect(Dates.between(Dates.startOfWeek(date), date), inInclusiveRange(0, 6));
      }
    });
  });
}
