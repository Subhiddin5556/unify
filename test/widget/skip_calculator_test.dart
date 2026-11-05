import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/domain/academic_period.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/profile/profile_screen.dart';
import 'package:unify/features/profile/skip_calculator_screen.dart';

import '../support/fake_repository.dart';
import '../support/sample_semester.dart';
import '../support/unify_test_app.dart';

/// The way from "you have missed 30" to "so can I miss Thursday".
///
/// The attendance card states a figure. The question a student has while
/// reading it is the one this screen answers, and it answers it with their own
/// timetable: what is left, and the rate that makes it last to the midterm or
/// to the end of the semester. Nothing here is predicted — every day counted
/// is a day the portal has put lessons on — which is most of what these tests
/// are about.
TimetableData _withAbsences({required int absent, int? limit}) {
  final List<DatedLesson> lessons = SampleSemester.lessons(kFixedNow);
  return TimetableData(
    semester: SampleSemester.semester(kFixedNow),
    dated: lessons,
    attendance: <CourseAttendance>[
      CourseAttendance(
        courseCode: 'BIO 108',
        courseName: 'Fundamentals of Biotechnology',
        present: 20,
        absent: absent,
        total: 96,
      ),
    ],
    absenceLimit: limit,
  );
}

Future<void> _open(WidgetTester tester, {TimetableData? data}) async {
  await pumpUnifyWithProviders(
    tester,
    const ProfileScreen(),
    repository: data == null
        ? null
        : FakeRepository(data: data, student: SampleSemester.student),
  );
  await tester.pump(const Duration(milliseconds: 600));
  await tester.tap(find.text('How many can I miss'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  testWidgets('the attendance card opens it', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));

    // Two ways out of the card, and they are different questions: one opens
    // the register, the other opens this.
    expect(find.text('Which lessons'), findsOneWidget);
    expect(find.text('How many can I miss'), findsOneWidget);

    await tester.tap(find.text('How many can I miss'));
    await tester.pumpAndSettle();

    expect(find.byType(SkipCalculatorScreen), findsOneWidget);
  });

  testWidgets('leads with what is left, not with what is gone', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 30));

    expect(find.text('18 left'), findsOneWidget);
    expect(
      find.text('of ${TimetableData.statedAbsenceLimit} allowed this semester'),
      findsOneWidget,
    );
  });

  testWidgets('the card says where you stand, not where the limit came from', (
    WidgetTester tester,
  ) async {
    // "48 of what, decided by whom" is a fair question and it used to be
    // answered in a footnote under the figure — in the one place a student
    // looks to find out whether they are all right. The card states the
    // standing instead, in every zone, and the calculator repeats neither.
    await pumpUnifyWithProviders(
      tester,
      const ProfileScreen(),
      repository: FakeRepository(
        data: _withAbsences(absent: 10),
        student: SampleSemester.student,
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('publishes no limit'), findsNothing);
    expect(find.text('Good attendance — keep it up.'), findsOneWidget);

    await tester.tap(find.text('How many can I miss'));
    await tester.pumpAndSettle();

    expect(find.textContaining('publishes'), findsNothing);
    expect(find.text('Good attendance — keep it up.'), findsNothing);
  });

  testWidgets('the portal\'s own limit still drives the figures', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 10, limit: 36));

    expect(find.text('26 left'), findsOneWidget);
    expect(find.text('of 36 allowed this semester'), findsOneWidget);
  });

  testWidgets('nothing left is said plainly, not as a negative number', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 52));

    expect(find.text('0 left'), findsOneWidget);
    expect(find.text('-4 left'), findsNothing);
    expect(find.textContaining('4 past the limit'), findsOneWidget);
  });

  testWidgets('the rate is the allowance spread over the days ahead', (
    WidgetTester tester,
  ) async {
    // The question the day-picker could not answer: not "can I miss
    // Thursday" but "what can I keep doing". Eighteen left over the rest of
    // the semester is a pace, and the pace is what changes a decision.
    await _open(tester, data: _withAbsences(absent: 30));

    expect(find.text('A pace that lasts'), findsOneWidget);
    expect(
      find.textContaining('until the semester ends on'),
      findsOneWidget,
      reason: 'a rate with no horizon on it means nothing',
    );
  });

  testWidgets('the day picker is gone', (WidgetTester tester) async {
    await _open(tester, data: _withAbsences(absent: 30));

    expect(find.text('Days ahead'), findsNothing);
    expect(find.text('Tap a day to count it as missed.'), findsNothing);
    expect(find.text('Clear'), findsNothing);
    expect(find.textContaining('Miss those and you are at'), findsNothing);
  });

  testWidgets('nothing left is a sentence, not a rate', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 52));

    expect(find.text('Nothing left to spend'), findsOneWidget);
    expect(find.textContaining('a day'), findsNothing);
    // And it is the one state the pace card colours.
    expect(
      tester.widget<Text>(find.text('Nothing left to spend')).style?.color,
      UColor.danger,
    );
  });

  testWidgets('an allowance that covers everything does not ration it', (
    WidgetTester tester,
  ) async {
    // A limit far past what is left on the timetable. Telling this student to
    // pace themselves at four lessons a day would be arithmetic nobody asked
    // for about a problem they do not have.
    await _open(tester, data: _withAbsences(absent: 0, limit: 5000));

    expect(find.text('Every lesson left'), findsOneWidget);
    expect(find.textContaining('until the semester ends on'), findsOneWidget);
    // The arithmetic under the answer is gone: the lessons-and-days line and
    // the one about spreading evenly reassured whoever wrote the screen, not
    // whoever opened it.
    expect(find.textContaining('lessons across'), findsNothing);
    expect(find.textContaining('Spread evenly'), findsNothing);
  });

  testWidgets('one horizon, and it is the end of the semester', (
    WidgetTester tester,
  ) async {
    // There was a Midterm/Semester switch here. It was two answers to one
    // question: a student rationing absences is rationing them to the end,
    // and a checkpoint in between changes the number without changing the
    // decision.
    final List<DatedLesson> lessons = SampleSemester.lessons(kFixedNow);
    await _open(
      tester,
      data: TimetableData(
        semester: SampleSemester.semester(kFixedNow),
        dated: lessons,
        periods: <AcademicPeriod>[
          AcademicPeriod(
            id: 'midterm',
            kind: PeriodKind.midterm,
            name: '',
            startDate: DateTime(2026, 10, 26),
            endDate: DateTime(2026, 10, 30),
          ),
        ],
        attendance: const <CourseAttendance>[
          CourseAttendance(
            courseCode: 'BIO 108',
            courseName: 'Fundamentals of Biotechnology',
            present: 20,
            absent: 30,
            total: 96,
          ),
        ],
      ),
    );

    // Even with a midterm sitting in the published timetable.
    expect(find.text('Midterm'), findsNothing);
    expect(find.text('Semester'), findsNothing);
    expect(find.textContaining('until the semester ends on'), findsOneWidget);
  });

  testWidgets('a semester with nothing ahead says so', (
    WidgetTester tester,
  ) async {
    await _open(
      tester,
      data: TimetableData(
        semester: SampleSemester.semester(kFixedNow),
        attendance: const <CourseAttendance>[
          CourseAttendance(
            courseCode: 'BIO 108',
            courseName: 'Fundamentals of Biotechnology',
            present: 20,
            absent: 4,
            total: 96,
          ),
        ],
      ),
    );

    expect(find.text('No more lessons ahead'), findsOneWidget);
    expect(find.text('A pace that lasts'), findsNothing);
    // The budget is still worth stating: it is what they have left whether or
    // not there is anything on the timetable to spend it on.
    expect(find.text('44 left'), findsOneWidget);
  });
}
