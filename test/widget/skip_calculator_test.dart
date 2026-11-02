import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/tokens.dart';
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
/// timetable: the days ahead, what each one costs, and what ticking them off
/// would leave. Nothing here is saved and nothing is predicted — which is
/// most of what these tests are about.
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

  testWidgets('says where the limit came from', (WidgetTester tester) async {
    // "48 of what, decided by whom" is the question the figure raises, and
    // the two possible answers are not worth the same. The registry's own
    // number is a fact about this student; the stated one is the university's
    // general figure, and a student deserves to know which they are reading.
    await _open(tester, data: _withAbsences(absent: 10));
    expect(
      find.textContaining('publishes no limit'),
      findsOneWidget,
      reason: 'the portal sends none today',
    );
  });

  testWidgets('and says so differently when the portal sent one', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 10, limit: 36));

    expect(find.textContaining('publishes this limit for you'), findsOneWidget);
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

  testWidgets('ticking days adds up against the allowance', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 30));

    // Before anything is ticked it explains itself rather than showing a
    // total of nothing.
    expect(find.text('Tap a day to count it as missed.'), findsOneWidget);
    expect(find.textContaining('Miss those and you are at'), findsNothing);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    expect(find.text('Tap a day to count it as missed.'), findsNothing);
    expect(find.textContaining('Miss those and you are at'), findsOneWidget);
    // The figure moved off 30, which is the whole point of the control.
    expect(find.text('Miss those and you are at 30 of 48'), findsNothing);
  });

  testWidgets('and clearing puts it back', (WidgetTester tester) async {
    await _open(tester, data: _withAbsences(absent: 30));

    // No Clear until there is something to clear: a control that does nothing
    // is a control a student has to work out.
    expect(find.text('Clear'), findsNothing);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Clear'), findsOneWidget);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    expect(find.text('Clear'), findsNothing);
    expect(find.text('Tap a day to count it as missed.'), findsOneWidget);
  });

  testWidgets('a selection that would pass the limit says so, in red', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 46));

    // Enough days to go past 48, ticked one at a time until it does.
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();

    expect(find.text('That would put you past the limit.'), findsOneWidget);
    final Finder total = find.textContaining('Miss those and you are at');
    expect(tester.widget<Text>(total).style?.color, UColor.danger);
  });

  testWidgets('nothing is saved: it is a calculator', (
    WidgetTester tester,
  ) async {
    await _open(tester, data: _withAbsences(absent: 30));
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    // The figure on the card is the register's, untouched by anything the
    // calculator was asked to imagine.
    expect(find.text('30 / ${TimetableData.statedAbsenceLimit}'), findsOneWidget);

    await tester.tap(find.text('How many can I miss'));
    await tester.pumpAndSettle();
    expect(find.text('Tap a day to count it as missed.'), findsOneWidget);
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
    expect(find.text('Days ahead'), findsNothing);
    // The budget is still worth stating: it is what they have left whether or
    // not there is anything on the timetable to spend it on.
    expect(find.text('44 left'), findsOneWidget);
  });
}
