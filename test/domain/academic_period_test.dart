import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/academic_period.dart';

/// What the app says about the academic year, and when it stays quiet.
///
/// Built from the university's published year table: an orientation week, runs
/// of teaching weeks, two midterm checkpoints, the exam session, a wrap-up and
/// a break. The hard part is not finding today's period — it is deciding that
/// most days deserve no banner at all.
AcademicPeriod _period(
  PeriodKind kind,
  String start,
  String end, [
  String name = 'x',
]) => AcademicPeriod(
  id: '$kind$start',
  kind: kind,
  name: name,
  startDate: DateTime.parse(start),
  endDate: DateTime.parse(end),
);

// Semester 1 of 2026–2027, as loaded.
final List<AcademicPeriod> kYear = <AcademicPeriod>[
  _period(PeriodKind.orientation, '2026-08-24', '2026-08-30'),
  _period(PeriodKind.teaching, '2026-08-31', '2026-10-18'),
  _period(PeriodKind.midterm, '2026-10-19', '2026-10-25', 'Midterm R/1'),
  _period(PeriodKind.teaching, '2026-10-26', '2026-12-13'),
  _period(PeriodKind.midterm, '2026-12-14', '2026-12-27', 'Midterm R/2'),
  _period(PeriodKind.exams, '2026-12-28', '2027-01-10', 'Exam session'),
  _period(PeriodKind.review, '2027-01-11', '2027-01-17'),
  _period(PeriodKind.breakTime, '2027-01-18', '2027-01-24'),
];

PeriodNotice? _on(String day) => periodNotice(DateTime.parse(day), kYear);

void main() {
  group('an ordinary week says nothing', () {
    test('mid-term-time teaching, far from anything', () {
      // 7 September is a teaching week with the first midterm six weeks off. A
      // banner here would be furniture, and furniture stops being read.
      expect(_on('2026-09-07'), isNull);
    });

    test('orientation week is not announced either', () {
      // You are already there; being told is no help.
      expect(_on('2026-08-24'), isNull);
    });
  });

  group('midterms and exams are announced', () {
    test('a fortnight before, and not a day sooner', () {
      // Midterm R/1 starts 19 October, so the window opens on the 5th.
      expect(_on('2026-10-05'), isNotNull, reason: 'exactly 14 days');
      expect(_on('2026-10-05')!.period.name, 'Midterm R/1');
      expect(_on('2026-10-05')!.isNow, isFalse);
      expect(_on('2026-10-04'), isNull, reason: '15 days is still too early');
    });

    test('with the days counted down', () {
      expect(_on('2026-10-12')!.daysAway, 7);
      expect(_on('2026-10-18')!.daysAway, 1);
    });

    test('and once it starts, it says so instead', () {
      final PeriodNotice notice = _on('2026-10-19')!;
      expect(notice.isNow, isTrue);
      expect(notice.daysAway, 0);
    });
  });

  group('a long period says which week of it this is', () {
    test('the exam session runs two weeks, so it counts them', () {
      expect(_on('2026-12-28')!.week, 1);
      expect(_on('2026-12-28')!.weeks, 2);
      expect(_on('2027-01-05')!.week, 2);
    });

    test('but a one-week midterm does not — "week 1 of 1" tells nobody', () {
      final PeriodNotice notice = _on('2026-10-20')!;
      expect(notice.week, isNull);
      expect(notice.weeks, isNull);
    });
  });

  group('what is happening now wins over what is next', () {
    test('being in a midterm beats the exam session two months off', () {
      expect(_on('2026-10-21')!.period.name, 'Midterm R/1');
      expect(_on('2026-10-21')!.isNow, isTrue);
    });

    test('a teaching week yields to the midterm it is about to run into', () {
      // 14 December is both inside nothing-worth-saying and one day from a
      // midterm — the midterm is the useful answer.
      final PeriodNotice notice = _on('2026-12-13')!;
      expect(notice.period.name, 'Midterm R/2');
      expect(notice.daysAway, 1);
    });
  });

  group('an empty timetable is explained rather than left blank', () {
    test('the break says it is the break', () {
      final PeriodNotice notice = _on('2027-01-20')!;
      expect(notice.period.kind, PeriodKind.breakTime);
      expect(notice.isNow, isTrue);
    });

    test('and so does the wrap-up', () {
      expect(_on('2027-01-12')!.period.kind, PeriodKind.review);
    });
  });

  test('outside the year entirely, nothing is said', () {
    expect(_on('2027-07-01'), isNull);
    expect(_on('2026-01-01'), isNull);
  });

  test('break round-trips through the wire name, which Dart cannot spell', () {
    expect(PeriodKind.parse('break'), PeriodKind.breakTime);
    expect(PeriodKind.breakTime.wireName, 'break');
    expect(PeriodKind.parse('midterm'), PeriodKind.midterm);
    // Anything unrecognised is an ordinary week, not a crash.
    expect(PeriodKind.parse('nonsense'), PeriodKind.teaching);
    expect(PeriodKind.parse(null), PeriodKind.teaching);
  });
}
