import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/courses/courses_screen.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

/// Attendance and marks, per subject.
///
/// The portal knows two things a printed timetable never could: how often you
/// were there, and what you scored. The numbers it sends for the first are not
/// usable as sent — `present_pct` divides by every lesson of the semester,
/// including the ones that have not happened — so the screen works them out
/// again, and these tests are mostly about that arithmetic reaching the page.
TimetableData _data({
  List<CourseAttendance>? attendance,
  List<CourseGrades> grades = const <CourseGrades>[],
}) => TimetableData(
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
  grades: grades,
);

Future<void> _pump(WidgetTester tester, {TimetableData? data}) async {
  await pumpUnifyWithProviders(
    tester,
    const CoursesScreen(),
    repository: FakeRepository(data: data ?? _data()),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  testWidgets('every subject is listed, by code', (WidgetTester tester) async {
    await _pump(tester);

    expect(find.text('Fundamentals of Biotechnology'), findsOneWidget);
    expect(find.text('BIO 108'), findsOneWidget);
    expect(find.text('Organic Chemistry'), findsOneWidget);
  });

  testWidgets('a rate counts the marked lessons, not the semester', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // The portal's own present_pct for Biotechnology is 18, because 79 of its
    // 96 lessons are unmarked. The student has attended every lesson anyone
    // took a decision about.
    expect(find.text('100'), findsOneWidget);
    expect(find.text('17 of 17 classes'), findsOneWidget);
    expect(find.text('79 not marked yet'), findsOneWidget);
    expect(find.text('18'), findsNothing);
  });

  testWidgets('one absence is named, and counted', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    expect(find.text('5 of 6 classes'), findsOneWidget);
    expect(find.textContaining('1 missed'), findsOneWidget);
    expect(find.text('83'), findsOneWidget);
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

    // A 0% ring would be a lie about a student who has missed nothing.
    expect(find.text('Nothing marked yet'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('a subject opens its register and its marks', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      data: _data(
        grades: const <CourseGrades>[
          CourseGrades(
            courseCode: 'CHEM 201',
            courseName: 'Organic Chemistry',
            entries: <GradeEntry>[
              GradeEntry(title: 'Midterm', score: 36, max: 40, weight: 0.4),
              GradeEntry(title: 'Final', max: 60),
            ],
          ),
        ],
      ),
    );

    await tester.tap(find.text('Organic Chemistry'));
    await tester.pumpAndSettle();

    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Absent'), findsOneWidget);
    expect(find.text('Marks'), findsWidgets);
    expect(find.text('Midterm'), findsOneWidget);
    expect(find.text('36 of 40'), findsOneWidget);
    // Work that has been set but not marked is shown, not hidden.
    expect(find.text('Final'), findsOneWidget);
    expect(find.text('Not marked yet'), findsOneWidget);
  });

  testWidgets('a subject with no marks says so rather than showing nothing', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('Organic Chemistry'));
    await tester.pumpAndSettle();

    expect(find.text('No marks yet'), findsOneWidget);
  });

  testWidgets('a student with no semester yet gets an empty state', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      data: _data(attendance: const <CourseAttendance>[]),
    );

    expect(find.text('No subjects yet'), findsOneWidget);
  });
}
