import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/profile/profile_screen.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

/// The allowance these tests read a figure against.
///
/// The constant rather than the number, so a university that changes its
/// allowance — a line in `env/portal.json`, no Dart edit — does not fail nine
/// tests about something else. What the default *is* is pinned once, by the
/// test named "the stated allowance is the university's own number", which is
/// the only place it should ever need changing.
const int _stated = TimetableData.statedAbsenceLimit;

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

/// A semester with a known number of absences in it, for the zone tests.
TimetableData _withAbsences({
  required int absent,
  int late = 0,
  int total = 96,
  int? limit,
}) => TimetableData(
  semester: _data().semester,
  attendance: <CourseAttendance>[
    CourseAttendance(
      courseCode: 'BIO 108',
      courseName: 'Fundamentals of Biotechnology',
      present: 40,
      absent: absent,
      late: late,
      total: total,
    ),
  ],
  // Null unless a test says otherwise, because that is what the portal sends
  // today: counts, and no limit to read them against.
  absenceLimit: limit,
);

/// Scrolls [finder] into view.
///
/// Profile opens on a photo that fills the top of the display, so everything
/// past the attendance card starts below the fold and is not built until it is
/// scrolled to — which is also the only way a student reaches it.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 300);
  await tester.pumpAndSettle();
}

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

  testWidgets('speciality and course show only when sent', (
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
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Sharipov Abubakr'), findsOneWidget);
    expect(find.text('250311027'), findsOneWidget);
    // The badge that used to sit here is gone: it told a student something
    // they could already tell from being signed in.
    expect(find.text('Active'), findsNothing);
    // Each fact on its own row, the value above and what it is underneath —
    // the shape Telegram's profile uses, and the one that stops a screen
    // reader announcing "Speciality colon" at a student.
    expect(find.text('310304-BENF Computer science'), findsOneWidget);
    expect(find.text('Speciality'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Course'), findsOneWidget);
  });

  testWidgets('and none of those lines appear when it does not', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // A "Speciality: —" row would be the app admitting it does not know, in
    // the one place a student looks to see themselves. No value, no row —
    // not even the caption that would have labelled it.
    expect(find.text('Speciality'), findsNothing);
    expect(find.text('Course'), findsNothing);
    expect(find.text('Active'), findsNothing);
  });

  testWidgets('the headline is the portal\'s own two numbers', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // One absence, counted by the portal's own register, against what the
    // university allows. The ratio is the whole point: "1" says nothing about
    // whether somebody can sit an exam, and "1 / 48" says it at a glance.
    expect(find.text('Absences this semester'), findsOneWidget);
    expect(find.text('1 / $_stated'), findsOneWidget);
    // One number and only one. A percentage beside it is a second way of
    // saying the same thing, and the two invite comparison rather than
    // answering the question.
    expect(find.text('Overall attendance'), findsNothing);
    expect(find.text('96%'), findsNothing);
    expect(find.text('18%'), findsNothing);
  });

  testWidgets('most of the allowance gone is said out loud', (
    WidgetTester tester,
  ) async {
    // 32 of 48 is past half and not yet past three quarters, so it warns
    // without claiming the exam is already lost. This is what the stated
    // allowance buys: the number a student is judged on, with the one thing
    // they would want told about it.
    await _pump(tester, data: _withAbsences(absent: 32));

    expect(find.text('32 / $_stated'), findsOneWidget);
    expect(find.text('Watch your attendance'), findsOneWidget);
    expect(find.textContaining('barred from exams'), findsNothing);
  });

  testWidgets('and past three quarters it stops being gentle', (
    WidgetTester tester,
  ) async {
    await _pump(tester, data: _withAbsences(absent: 40));

    expect(find.text('40 / $_stated'), findsOneWidget);
    expect(find.textContaining('barred from exams'), findsOneWidget);
  });

  testWidgets('a late arrival is not an absence', (WidgetTester tester) async {
    // The reported bug: the card said two more than the portal\'s own web
    // profile, and the two were late marks. The portal keeps `late` in its own
    // column, apart from `absent`, so the app was being stricter than the
    // university about a number that decides whether somebody sits an exam.
    // One constant — kLateWeight — if the registry ever says otherwise.
    await _pump(tester, data: _withAbsences(absent: 10, late: 2));
    expect(find.text('10 / $_stated'), findsOneWidget);
    expect(find.text('12 / $_stated'), findsNothing);
  });

  testWidgets('a limit from the portal brings the zones back', (
    WidgetTester tester,
  ) async {
    // The moment `absence_limit` arrives, the figure is read against it and
    // the colours mean something again: green while there is room, amber past
    // half, red past three quarters.
    await _pump(tester, data: _withAbsences(absent: 1, limit: 36));
    expect(find.text('Absences this semester'), findsOneWidget);
    expect(tester.widget<Text>(find.text('1 / 36')).style?.color, UColor.safe);
    expect(find.text('Watch your attendance'), findsNothing);

    await _pump(tester, data: _withAbsences(absent: 18, limit: 36));
    expect(tester.widget<Text>(find.text('18 / 36')).style?.color, UColor.now);
    expect(find.text('Watch your attendance'), findsOneWidget);

    await _pump(tester, data: _withAbsences(absent: 27, limit: 36));
    expect(
      tester.widget<Text>(find.text('27 / 36')).style?.color,
      UColor.danger,
    );
    expect(
      find.text('Critical: you are at risk of being barred from exams.'),
      findsOneWidget,
    );
  });

  testWidgets('over a stated limit it keeps counting, and stays red', (
    WidgetTester tester,
  ) async {
    // Someone at 38 needs to see 38, not a bar that stopped at 36.
    await _pump(tester, data: _withAbsences(absent: 38, limit: 36));

    expect(find.text('38 / 36'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('38 / 36')).style?.color,
      UColor.danger,
    );
  });

  testWidgets(
    'hours against a stated limit, the moment the portal sends them',
    (WidgetTester tester) async {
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
      // 30 of 36 is past three quarters.
      expect(
        find.text('Critical: you are at risk of being barred from exams.'),
        findsOneWidget,
      );
    },
  );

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
      tester.widget<Text>(find.text('34 / 36')).style?.color,
      UColor.danger,
    );
  });

  testWidgets('grades and GPA say they are not available, in a line', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // Still said — blank would read as a student with no marks, which is a
    // different fact (`docs/portal-api.md`) — but no longer a card of its own.
    // It was the biggest thing on Profile that said nothing about the
    // student, and it stays there until the portal grows an endpoint.
    expect(
      find.textContaining('does not publish grades or GPA'),
      findsOneWidget,
    );
    expect(find.text('Grades · GPA'), findsNothing);
    expect(find.text('Not available yet'), findsNothing);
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
      await _scrollTo(tester, find.text('Culturology'));

      expect(find.text('Culturology'), findsOneWidget);
      expect(find.text('SS 201'), findsOneWidget);
      expect(find.text('78 of 100 · B+'), findsOneWidget);
      expect(find.text('48 of 100'), findsOneWidget);
    });

    testWidgets('a failing subject is the one coloured red', (
      WidgetTester tester,
    ) async {
      await pumpWithMarks(tester);
      await _scrollTo(tester, find.text('48 of 100'));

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

      await _scrollTo(tester, find.text('Culturology'));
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

      await _scrollTo(tester, find.text('Organic Chemistry'));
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

  testWidgets('a low rate alone does not raise the absence banner', (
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

    // Three absences of ten lessons — a 30% rate, and nowhere near the limit
    // a student is actually judged on. The banner follows the allowance, not
    // the rate: a bad month early in a semester is not grounds for a warning.
    expect(find.text('3 / $_stated'), findsOneWidget);
    expect(find.text('Watch your attendance'), findsNothing);
  });

  testWidgets('nor does a very low one, with few absences behind it', (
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

    expect(find.text('5 / $_stated'), findsOneWidget);
    expect(find.textContaining('barred from exams'), findsNothing);
  });

  testWidgets('a semester with nothing marked has nothing missed', (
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
    expect(find.text('0 / $_stated'), findsOneWidget);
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
    expect(find.text('0 / $_stated'), findsOneWidget);
    expect(find.textContaining('risk being barred'), findsNothing);
  });

  testWidgets('there is a way out, at the bottom', (WidgetTester tester) async {
    await _pump(tester);

    // Profile is a long screen, so the rows below the fold are not built until
    // they are scrolled to — which is also the only way a student reaches them.
    await tester.scrollUntilVisible(find.text('Sign out'), 400);
    expect(find.text('Sign out'), findsOneWidget);
  });

  group('where you stand is said in every zone', () {
    testWidgets('well inside the allowance, and said so', (
      WidgetTester tester,
    ) async {
      await _pump(tester, data: _withAbsences(absent: 2));

      expect(find.text('Good attendance — keep it up.'), findsOneWidget);
      // And not the footnote about whose figure 48 is, which is what a
      // student used to get in the place this sentence is in.
      expect(find.textContaining('stated allowance'), findsNothing);
    });

    testWidgets('past half, it stops encouraging', (WidgetTester tester) async {
      await _pump(tester, data: _withAbsences(absent: 30));

      expect(find.text('Watch your attendance'), findsOneWidget);
      expect(find.text('Good attendance — keep it up.'), findsNothing);
    });

    testWidgets('past three quarters, it names the consequence', (
      WidgetTester tester,
    ) async {
      await _pump(tester, data: _withAbsences(absent: 40));

      expect(find.textContaining('barred from exams'), findsOneWidget);
      expect(find.text('You are over the limit.'), findsNothing);
    });

    testWidgets('and past the limit it stops talking about risk', (
      WidgetTester tester,
    ) async {
      // Being barred is a risk until it is not. Someone at 52 of 48 is not
      // at risk of anything; they are over, and the sentence says that.
      await _pump(tester, data: _withAbsences(absent: 52));

      expect(find.text('You are over the limit.'), findsOneWidget);
      expect(find.textContaining('at risk'), findsNothing);
    });
  });
}
