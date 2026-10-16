import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/profile/profile_screen.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

/// The Profile tab: who the student is, what they are taking, how they are
/// doing.
///
/// The portal knows something a printed timetable never could — how often you
/// were there — but the numbers it sends are not usable as sent:
/// `present_pct` divides by every lesson of the semester, including the ones
/// that have not happened. So the screen works the rate out again over the
/// lessons someone actually took a decision about, and these tests are mostly
/// about that arithmetic reaching the page.
TimetableData _data({List<CourseAttendance>? attendance}) => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
  attendance:
      attendance ??
      const <CourseAttendance>[
        CourseAttendance(
          courseCode: 'BIO 108',
          courseName: 'Fundamentals of Biotechnology',
          present: 17,
          notMarked: 79,
          total: 96,
        ),
        CourseAttendance(
          courseCode: 'CHEM 201',
          courseName: 'Organic Chemistry',
          present: 5,
          absent: 1,
          notMarked: 42,
          total: 48,
        ),
      ],
);

Future<void> _pump(WidgetTester tester, {TimetableData? data}) async {
  await pumpUnifyWithProviders(
    tester,
    const ProfileScreen(),
    repository: FakeRepository(data: data ?? _data()),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  testWidgets('the student is named, with their group', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // Nothing here is editable, and nothing is invented: it is what the portal
    // said about them at sign-in.
    expect(find.text('Shahzod Karimov'), findsOneWidget);
    expect(find.text('CS-2A'), findsOneWidget);
  });

  testWidgets('one figure for the semester, over the marked lessons only', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // 22 present of 23 expected across both subjects. The portal's own
    // percentages are 18 and 10, because they divide by every lesson of the
    // semester including the 121 nobody has marked.
    expect(find.text('96%'), findsOneWidget);
    expect(find.text('Overall attendance'), findsOneWidget);
    expect(find.text('22 of 23 classes attended'), findsOneWidget);
    expect(find.text('18%'), findsNothing);
    // Per-subject percentages are gone: eight cards of numbers is a wall.
    expect(find.text('100%'), findsNothing);
    expect(find.text('83%'), findsNothing);
  });

  testWidgets('a healthy semester gets no banner at all', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    expect(find.text('Your attendance is getting low'), findsNothing);
    expect(find.text('Attendance critically low'), findsNothing);
  });

  testWidgets('below 75% it says attendance is getting low', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      data: _data(
        attendance: const <CourseAttendance>[
          CourseAttendance(
            courseCode: 'BIO 108',
            courseName: 'Fundamentals of Biotechnology',
            present: 7,
            absent: 3,
            total: 10,
          ),
        ],
      ),
    );

    expect(find.text('70%'), findsOneWidget);
    expect(find.text('Your attendance is getting low'), findsOneWidget);
    expect(find.text('Attendance critically low'), findsNothing);
  });

  testWidgets('below 60% it says they risk being barred from exams', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      data: _data(
        attendance: const <CourseAttendance>[
          CourseAttendance(
            courseCode: 'BIO 108',
            courseName: 'Fundamentals of Biotechnology',
            present: 5,
            absent: 5,
            total: 10,
          ),
        ],
      ),
    );

    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Attendance critically low'), findsOneWidget);
    expect(
      find.textContaining('risk being barred from exams'),
      findsOneWidget,
    );
  });

  testWidgets('a subject with nothing marked has no percentage at all', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      data: _data(
        attendance: const <CourseAttendance>[
          CourseAttendance(
            courseCode: 'BIO 201',
            courseName: 'Cell Biology',
            notMarked: 48,
            total: 48,
          ),
        ],
      ),
    );

    // A 0% would be a lie about a student who has missed nothing, and a
    // warning banner over it would be worse.
    expect(find.text('—'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
    expect(find.text('Attendance critically low'), findsNothing);
  });

  testWidgets('a student with no semester yet still has a profile', (
    WidgetTester tester,
  ) async {
    await _pump(tester, data: _data(attendance: const <CourseAttendance>[]));

    // The student is still themselves with no semester published: photo, name,
    // and nothing pretending to be data.
    expect(find.text('Shahzod Karimov'), findsOneWidget);
    expect(find.text('Overall attendance'), findsNothing);
    expect(find.text('Attendance critically low'), findsNothing);
  });

  testWidgets('there is a way out, at the bottom', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // Profile is a long screen, so the rows below the fold are not built until
    // they are scrolled to — which is also the only way a student reaches them.
    await tester.scrollUntilVisible(find.text('Sign out'), 400);
    expect(find.text('Sign out'), findsOneWidget);
  });
}
