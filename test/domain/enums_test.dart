import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models/enums.dart';

void main() {
  group('WeekParity', () {
    test('blank means every week, which is the documented default', () {
      expect(WeekParity.tryParse(''), WeekParity.all);
      expect(WeekParity.tryParse(null), WeekParity.all);
    });

    test('parses the allowed values and rejects the rest', () {
      expect(WeekParity.tryParse('all'), WeekParity.all);
      expect(WeekParity.tryParse('ODD'), WeekParity.odd);
      expect(WeekParity.tryParse(' even '), WeekParity.even);
      // An invalid week blocks publishing, so this must not fall back.
      expect(WeekParity.tryParse('fortnightly'), isNull);
      expect(WeekParity.tryParse('1'), isNull);
    });

    test('decides whether a lesson runs in a given week', () {
      expect(WeekParity.all.runsIn(oddWeek: true), isTrue);
      expect(WeekParity.all.runsIn(oddWeek: false), isTrue);
      expect(WeekParity.odd.runsIn(oddWeek: true), isTrue);
      expect(WeekParity.odd.runsIn(oddWeek: false), isFalse);
      expect(WeekParity.even.runsIn(oddWeek: false), isTrue);
      expect(WeekParity.even.runsIn(oddWeek: true), isFalse);
    });
  });

  group('Subgroup', () {
    test('blank and "all" mean the whole group', () {
      expect(Subgroup.tryParse(''), Subgroup.all);
      expect(Subgroup.tryParse(null), Subgroup.all);
      expect(Subgroup.tryParse('all'), Subgroup.all);
    });

    test('accepts only 1 and 2', () {
      expect(Subgroup.tryParse('1'), 1);
      expect(Subgroup.tryParse('2'), 2);
      expect(Subgroup.tryParse('3'), isNull);
      expect(Subgroup.tryParse('0'), isNull);
      expect(Subgroup.tryParse('one'), isNull);
    });

    test('a whole-group lesson belongs to every student', () {
      expect(Subgroup.matches(Subgroup.all, 1), isTrue);
      expect(Subgroup.matches(Subgroup.all, 2), isTrue);
      expect(Subgroup.matches(1, 1), isTrue);
      expect(Subgroup.matches(1, 2), isFalse);
    });
  });

  group('LessonType', () {
    test('falls back to Lecture when blank, as the template documents', () {
      expect(LessonType.parse(''), LessonType.lecture);
      expect(LessonType.parse(null), LessonType.lecture);
    });

    test('parses known types and does not block on unknown ones', () {
      expect(LessonType.parse('Lecture'), LessonType.lecture);
      expect(LessonType.parse('lab'), LessonType.lab);
      expect(LessonType.parse(' Seminar '), LessonType.seminar);
      expect(LessonType.parse('Colloquium'), LessonType.other);
    });
  });
}
