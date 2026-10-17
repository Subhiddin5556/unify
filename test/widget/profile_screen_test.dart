import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/tokens.dart';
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

  testWidgets('the student is named, with the code they signed in with', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // Nothing here is editable, and nothing is invented: it is what the portal
    // said about them at sign-in.
    expect(find.text('Shahzod Karimov'), findsOneWidget);
    expect(find.text('210145'), findsOneWidget);
    expect(find.text('CS-2A'), findsOneWidget);
  });

  testWidgets('speciality, course and Active show only when sent', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(
      tester,
      const ProfileScreen(),
      repository: FakeRepository(
        data: _data(),
        student: const StudentProfile(
          username: '250311027',
          name: 'Sharipov Abubakr',
          programme: 'Computer science',
          specialityCode: '310304-BENF',
          year: '2',
          isActive: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Sharipov Abubakr'), findsOneWidget);
    expect(find.text('250311027'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(
      find.text('Speciality: 310304-BENF Computer science'),
      findsOneWidget,
    );
    expect(find.text('Course: 2'), findsOneWidget);
  });

  testWidgets('and none of those lines appear when it does not', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // A "Speciality: —" row would be the app admitting it does not know, in
    // the one place a student looks to see themselves.
    expect(find.textContaining('Speciality:'), findsNothing);
    expect(find.textContaining('Course:'), findsNothing);
    expect(find.text('Active'), findsNothing);
  });

  testWidgets('absences are counted against the classes actually marked', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // One absence out of the 23 lessons someone has decided about. The portal
    // reports this subject at 10% present, because it divides by all 48
    // lessons of the semester including the 42 nobody has marked.
    expect(find.text('Classes missed this semester'), findsOneWidget);
    expect(find.text('1 of 23'), findsOneWidget);
    expect(find.text('96%'), findsOneWidget);
    expect(find.text('18%'), findsNothing);
    // Per-subject percentages are gone: eight cards of numbers is a wall.
    expect(find.text('100%'), findsNothing);
    expect(find.text('83%'), findsNothing);
  });

  testWidgets('hours against a stated limit, the moment the portal sends them', (
    WidgetTester tester,
  ) async {
    // What the portal's own web profile shows. Nothing sends these yet, so
    // this is the card proving it is ready for them.
    await _pump(
      tester,
      data: TimetableData(
        semester: _data().semester,
        attendance: _data().attendance,
        absenceHours: 30,
        absenceLimit: 36,
      ),
    );

    expect(find.text('Absence hours this semester'), findsOneWidget);
    expect(find.text('30 / 36'), findsOneWidget);
    expect(
      find.textContaining('approaching the critical threshold of 36'),
      findsOneWidget,
    );
  });

  testWidgets('at 90% of the limit it stops hedging', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      data: TimetableData(
        semester: _data().semester,
        attendance: _data().attendance,
        absenceHours: 34,
        absenceLimit: 36,
      ),
    );

    expect(find.text('34 / 36'), findsOneWidget);
    expect(
      find.textContaining('can be barred from exams'),
      findsOneWidget,
    );
  });

  testWidgets('grades and GPA say they are not available', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // Not blank: an empty card reads as a student with no marks, which is a
    // different fact. See PORTAL-REQUEST.md.
    expect(find.text('Grades · GPA'), findsOneWidget);
    expect(find.text('Not available yet'), findsOneWidget);
  });

  group('once the portal publishes marks', () {
    const Grades marks = Grades(
      gpa: Gpa(current: 3.72, cumulative: 3.65, scale: 4),
      courses: <CourseGrades>[
        CourseGrades(
          courseCode: 'SS 201',
          courseName: 'Culturology',
          score: 78,
          max: 100,
          letter: 'B+',
          entries: <GradeEntry>[
            GradeEntry(title: 'Midterm', score: 36, max: 40, weight: 0.4),
            GradeEntry(title: 'Final', max: 60, weight: 0.6),
          ],
        ),
        CourseGrades(
          courseCode: 'CHEM 201',
          courseName: 'Organic Chemistry',
          score: 48,
          max: 100,
        ),
      ],
    );

    Future<void> pumpWithMarks(WidgetTester tester) async {
      await pumpUnifyWithProviders(
        tester,
        const ProfileScreen(),
        repository: FakeRepository(data: _data())..marks = marks,
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('both GPA figures show, with the scale beside them', (
      WidgetTester tester,
    ) async {
      await pumpWithMarks(tester);

      expect(find.text('3.72'), findsOneWidget);
      expect(find.text('3.65'), findsOneWidget);
      expect(find.text('Current semester'), findsOneWidget);
      expect(find.text('Cumulative'), findsOneWidget);
      // "3.72" out of 4 and out of 5 are different pieces of news.
      expect(find.text('out of 4'), findsNWidgets(2));
    });

    testWidgets('one row per subject, with its own figure', (
      WidgetTester tester,
    ) async {
      await pumpWithMarks(tester);

      expect(find.text('Culturology'), findsOneWidget);
      expect(find.text('SS 201'), findsOneWidget);
      expect(find.text('78 of 100 · B+'), findsOneWidget);
      expect(find.text('48 of 100'), findsOneWidget);
    });

    testWidgets('a failing subject is the one coloured red', (
      WidgetTester tester,
    ) async {
      await pumpWithMarks(tester);

      // Green at 80 and amber in the middle would repaint the app's
      // vocabulary — amber means *now* — and turn a list of subjects into a
      // scoreboard. Only the fact worth acting on gets a colour.
      final Text failing = tester.widget<Text>(find.text('48 of 100'));
      expect(failing.style?.color, UColor.danger);

      final Text passing = tester.widget<Text>(find.text('78 of 100 · B+'));
      expect(passing.style?.color, UColor.textPrimary);
    });

    testWidgets('tapping a subject opens its breakdown, and closes it', (
      WidgetTester tester,
    ) async {
      await pumpWithMarks(tester);

      expect(find.text('Midterm'), findsNothing);

      await tester.tap(find.text('Culturology'));
      await tester.pumpAndSettle();

      expect(find.text('Midterm'), findsOneWidget);
      expect(find.text('36 of 40'), findsOneWidget);
      expect(find.text('40% of the subject'), findsOneWidget);
      // Work that has been set but not marked is shown, not hidden.
      expect(find.text('Final'), findsOneWidget);
      expect(find.text('Not marked yet'), findsOneWidget);

      await tester.tap(find.text('Culturology'));
      await tester.pumpAndSettle();
      expect(find.text('Midterm'), findsNothing);
    });

    testWidgets('a subject with no breakdown does not pretend to expand', (
      WidgetTester tester,
    ) async {
      await pumpWithMarks(tester);

      await tester.tap(find.text('Organic Chemistry'));
      await tester.pumpAndSettle();
      // Nothing to open, and nothing opened.
      expect(find.text('Midterm'), findsNothing);
    });
  });

  testWidgets('the notifications help button is gone', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    await tester.scrollUntilVisible(find.text('Sign out'), 400);
    expect(find.textContaining('notifications not coming'), findsNothing);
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
    expect(find.text('3 of 10'), findsOneWidget);
    expect(find.text('Your attendance is getting low'), findsOneWidget);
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
    expect(find.text('5 of 10'), findsOneWidget);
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
    expect(find.text('Nothing marked yet'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
    expect(find.textContaining('risk being barred'), findsNothing);
  });

  testWidgets('a student with no semester yet still has a profile', (
    WidgetTester tester,
  ) async {
    await _pump(tester, data: _data(attendance: const <CourseAttendance>[]));

    // The student is still themselves with no semester published: photo, name,
    // and nothing pretending to be data.
    expect(find.text('Shahzod Karimov'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.textContaining('risk being barred'), findsNothing);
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
