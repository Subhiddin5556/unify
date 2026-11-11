import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/today/today_screen.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

// Monday 5 October 2026. The semester comfortably contains it.
final DateTime kMonday = DateTime(2026, 10, 5);

DatedLesson _lesson(
  String code,
  int startHour,
  int startMinute,
  int endHour,
  int endMinute,
  String subject, {
  bool isCancelled = false,
}) => DatedLesson(
  date: kMonday,
  start: LocalTime(startHour, startMinute),
  end: LocalTime(endHour, endMinute),
  subject: subject,
  courseCode: code,
  room: '204',
  teacher: 'Dr. Elena Vasquez',
  isCancelled: isCancelled,
);

TimetableData _data({List<DatedLesson>? lessons}) => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
  dated:
      lessons ??
      <DatedLesson>[
        _lesson('MATH 201', 8, 0, 9, 20, 'Linear Algebra'),
        _lesson('CS 201', 9, 30, 10, 50, 'Data Structures'),
        _lesson('CS 205', 11, 0, 12, 20, 'Operating Systems'),
      ],
);

Future<void> _pumpToday(
  WidgetTester tester, {
  required DateTime now,
  TimetableData? data,
}) async {
  await pumpUnifyWithProviders(
    tester,
    const TodayScreen(),
    now: now,
    repository: FakeRepository(data: data ?? _data()),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('during a class: NOW, the subject, and the minutes left', (
    WidgetTester tester,
  ) async {
    // 10:00, half way through Data Structures (09:30–10:50).
    await _pumpToday(tester, now: DateTime(2026, 10, 5, 10));

    expect(find.text('NOW'), findsOneWidget);
    expect(find.text('NEXT'), findsNothing);
    // The subject appears twice: once in the hero, once in the timeline.
    expect(find.text('Data Structures'), findsWidgets);
    // 50 minutes left, in the ring.
    expect(find.text('50'), findsOneWidget);
  });

  testWidgets('between classes: NEXT and a countdown', (
    WidgetTester tester,
  ) async {
    // 10:55, five minutes after Data Structures ended.
    await _pumpToday(tester, now: DateTime(2026, 10, 5, 10, 55));

    expect(find.text('NEXT'), findsOneWidget);
    expect(find.text('NOW'), findsNothing);
    expect(find.text('Operating Systems'), findsWidgets);
    expect(find.text('in 5 min'), findsOneWidget);
  });

  testWidgets('after the last class: done, and nothing about what is next', (
    WidgetTester tester,
  ) async {
    await _pumpToday(tester, now: DateTime(2026, 10, 5, 13));

    expect(find.text("You're done for today"), findsOneWidget);
    expect(find.text('NOW'), findsNothing);
    expect(find.text('NEXT'), findsNothing);
    // And no Tomorrow card either. The day is finished, and a card under
    // "You're done for today" naming tomorrow's first lesson turned the one
    // moment a student has nothing left to do back into a countdown. See
    // `_TomorrowSlot`.
    expect(find.text('TOMORROW'), findsNothing);
    expect(find.text('No classes tomorrow. Sleep in.'), findsNothing);
    // The day's lessons are still listed, all of them in the past.
    expect(find.text('Linear Algebra'), findsOneWidget);
  });

  testWidgets('while the day is still running, tomorrow is on the screen', (
    WidgetTester tester,
  ) async {
    // 10:00, in the middle of Data Structures. The other half of the test
    // above: the card goes when the day ends, not when the app is built.
    await _pumpToday(tester, now: DateTime(2026, 10, 5, 10));

    expect(find.text('TOMORROW'), findsOneWidget);
  });

  testWidgets('a day with no lessons at all keeps its Tomorrow card', (
    WidgetTester tester,
  ) async {
    // Tuesday — nothing on it, so nothing was finished. A weekend or a
    // holiday is not a day anybody got to the end of, and "No classes
    // tomorrow. Sleep in." is the most useful line on it.
    await _pumpToday(tester, now: DateTime(2026, 10, 6, 10));

    expect(find.text("You're done for today"), findsNothing);
    expect(find.text('TOMORROW'), findsOneWidget);
  });

  testWidgets('a day the portal published nothing for is a day off', (
    WidgetTester tester,
  ) async {
    // Which is how a university holiday reaches the app now: the portal sends
    // no lessons for the day, and there is no named holiday to show.
    await _pumpToday(
      tester,
      now: DateTime(2026, 10, 5, 10),
      data: _data(lessons: const <DatedLesson>[]),
    );

    expect(find.text('Nothing on today.'), findsOneWidget);
    expect(find.text('NOW'), findsNothing);
    expect(find.text('Data Structures'), findsNothing);
  });

  testWidgets('a weekend with nothing on says so kindly', (
    WidgetTester tester,
  ) async {
    // Sunday 11 October. The lessons are all on Mondays.
    await _pumpToday(tester, now: DateTime(2026, 10, 11, 10));

    expect(find.text('No classes this weekend.'), findsOneWidget);
    expect(find.text('NOW'), findsNothing);
  });

  testWidgets('a weekday with nothing on is a free day, not an error', (
    WidgetTester tester,
  ) async {
    // Tuesday 6 October — no Tuesday lessons in this timetable.
    await _pumpToday(tester, now: DateTime(2026, 10, 6, 10));

    expect(find.text('Nothing on today.'), findsOneWidget);
    // Nothing here reads like a failure.
    expect(find.textContaining('Error'), findsNothing);
  });

  testWidgets('a cancelled lesson is still shown, marked', (
    WidgetTester tester,
  ) async {
    await _pumpToday(
      tester,
      now: DateTime(2026, 10, 5, 10),
      data: _data(
        lessons: <DatedLesson>[
          _lesson('MATH 201', 8, 0, 9, 20, 'Linear Algebra'),
          _lesson('CS 201', 9, 30, 10, 50, 'Data Structures'),
          _lesson(
            'CS 205',
            11,
            0,
            12,
            20,
            'Operating Systems',
            isCancelled: true,
          ),
        ],
      ),
    );

    // It must not vanish — a student needs to know it was cancelled.
    expect(find.text('Operating Systems'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
  });
}
