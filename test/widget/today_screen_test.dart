import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/today/today_screen.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

// Monday 5 October 2026. The semester comfortably contains it.
final DateTime kMonday = DateTime(2026, 10, 5);
const String kCourseId = 'test-course';

final Course kCourse = Course(
  id: kCourseId,
  shortName: 'CS-2A',
  title: 'Computer Science · Year 2 · Group A',
  hasSubgroups: true,
  updatedAt: DateTime(2026, 9),
);

Lesson _lesson(
  String id,
  int startHour,
  int startMinute,
  int endHour,
  int endMinute,
  String subject,
) => Lesson(
  id: id,
  courseId: kCourseId,
  weekday: DateTime.monday,
  start: LocalTime(startHour, startMinute),
  end: LocalTime(endHour, endMinute),
  subject: subject,
  room: '204',
  teacher: 'Dr. Elena Vasquez',
);

TimetableData _data({
  List<Lesson>? lessons,
  List<Holiday> holidays = const <Holiday>[],
}) => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
  holidays: holidays,
  lessons:
      lessons ??
      <Lesson>[
        _lesson('l1', 8, 0, 9, 20, 'Linear Algebra'),
        _lesson('l2', 9, 30, 10, 50, 'Data Structures'),
        _lesson('l3', 11, 0, 12, 20, 'Operating Systems'),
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
    subgroup: Subgroup.all,
    repository: FakeRepository(course_: kCourse, data: data ?? _data()),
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

  testWidgets('after the last class: done, with tomorrow', (
    WidgetTester tester,
  ) async {
    await _pumpToday(tester, now: DateTime(2026, 10, 5, 13));

    expect(find.text("You're done for today"), findsOneWidget);
    expect(find.text('NOW'), findsNothing);
    expect(find.text('NEXT'), findsNothing);
    // The day's lessons are still listed, all of them in the past.
    expect(find.text('Linear Algebra'), findsOneWidget);
  });

  testWidgets('a holiday names itself and shows no lessons', (
    WidgetTester tester,
  ) async {
    await _pumpToday(
      tester,
      now: DateTime(2026, 10, 5, 10),
      data: _data(
        holidays: <Holiday>[
          Holiday(
            id: 'h1',
            name: 'Autumn break',
            startDate: DateTime(2026, 10, 5),
            endDate: DateTime(2026, 10, 9),
          ),
        ],
      ),
    );

    expect(find.text('Autumn break'), findsOneWidget);
    expect(find.text('NOW'), findsNothing);
    // Lessons are replaced, not merely hidden behind the holiday card.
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
    await pumpUnifyWithProviders(
      tester,
      const TodayScreen(),
      now: DateTime(2026, 10, 5, 10),
      subgroup: Subgroup.all,
      repository: FakeRepository(
        course_: kCourse,
        data: TimetableData(
          semester: _data().semester,
          lessons: _data().lessons,
          changes: <LessonChange>[
            LessonChange(
              id: 'c1',
              courseId: kCourseId,
              date: kMonday,
              kind: ChangeKind.cancelled,
              lessonId: 'l3',
              note: 'Prof. Holt is away.',
              createdAt: DateTime(2026, 10, 4),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    // It must not vanish — a student needs to know it was cancelled.
    expect(find.text('Operating Systems'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Prof. Holt is away.'), findsOneWidget);
  });
}
