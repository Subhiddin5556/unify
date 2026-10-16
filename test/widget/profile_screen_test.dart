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

  testWidgets('every subject is listed under Enrolled courses', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    expect(find.text('Enrolled courses'), findsOneWidget);
    expect(
      find.text('BIO 108 Fundamentals of Biotechnology'),
      findsOneWidget,
    );
    expect(find.text('CHEM 201 Organic Chemistry'), findsOneWidget);
  });

  testWidgets('the rate counts the marked lessons, not the semester', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // The portal's own present_pct for Biotechnology is 18, because 79 of its
    // 96 lessons are unmarked. The student has attended every lesson anyone
    // took a decision about.
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('18%'), findsNothing);
  });

  testWidgets('the raw counts are shown as the portal sent them', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    expect(
      find.text('17 present · 0 absent · 0 late · 0 excused'),
      findsOneWidget,
    );
    expect(
      find.text('5 present · 1 absent · 0 late · 0 excused'),
      findsOneWidget,
    );
    expect(find.text('79 of 96 not marked yet'), findsOneWidget);
  });

  testWidgets('one absence pulls the rate down to 83%', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    expect(find.text('83%'), findsOneWidget);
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

    // A 0% would be a lie about a student who has missed nothing. Once for the
    // subject, once for the semester above it.
    expect(find.text('—'), findsNWidgets(2));
    expect(find.text('0%'), findsNothing);
  });

  testWidgets('the semester is summed above the subjects', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // 22 attended of 23 expected across the two subjects.
    expect(find.text('This semester'), findsOneWidget);
    expect(find.text('96%'), findsOneWidget);
    expect(find.text('2 subjects · 23 classes marked'), findsOneWidget);
  });

  testWidgets('a student with no semester yet still has a profile', (
    WidgetTester tester,
  ) async {
    await _pump(tester, data: _data(attendance: const <CourseAttendance>[]));

    expect(find.text('Shahzod Karimov'), findsOneWidget);
    expect(find.text('No subjects yet'), findsOneWidget);
    expect(find.text('ATTENDANCE'), findsNothing);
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
