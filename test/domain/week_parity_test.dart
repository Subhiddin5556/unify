import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models/semester.dart';
import 'package:unify/domain/week_parity.dart';

/// A semester starting Wednesday 2 September 2026, so week 1 is the
/// Monday–Sunday week that *contains* it: 31 Aug – 6 Sep.
Semester semester() => Semester(
  id: 's1',
  name: 'Autumn 2026',
  startDate: DateTime(2026, 9, 2),
  endDate: DateTime(2026, 12, 20),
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
}
