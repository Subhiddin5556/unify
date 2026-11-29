import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unify/data/notification_preferences.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/grades/course_screen.dart';
import 'package:unify/features/grades/grades_screen.dart';
import 'package:unify/features/grades/weight_bar.dart';
import 'package:unify/services/marks/mark_alerts.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

GradeNode _node({
  required String name,
  required double percent,
  int? scorePct,
  double? score,
  DateTime? on,
}) => GradeNode(
  name: name,
  maxScore: 100,
  percent: percent,
  depth: 0,
  scorePct: scorePct,
  score: score,
  gradedOn: on,
);

/// 83 on the first midterm: 24.9 banked, 5.1 gone, a ceiling of 94.9.
GradeCourse _cs105() => GradeCourse(
  code: 'CS 105',
  title: 'Information technology',
  teacher: 'Kholiqov Odina',
  section: 'For CS1 AI1',
  controlType: 'exam',
  credits: 4,
  finalRaw: 'IP (25)',
  components: <GradeNode>[
    _node(
      name: 'Midterm 1',
      percent: 30,
      scorePct: 83,
      score: 83,
      on: DateTime(2026, 10, 22),
    ),
    _node(name: 'Midterm 2', percent: 30),
    _node(name: 'Exam', percent: 40),
  ],
);

/// Full marks so far: nothing lost, and still able to reach a hundred.
GradeCourse _cs107() => GradeCourse(
  code: 'CS 107',
  title: 'Fundamentals of Algorithms',
  teacher: 'Sherov Eraj',
  section: 'For CS1 AI1',
  controlType: 'exam',
  credits: 6,
  finalRaw: 'IP (30)',
  components: <GradeNode>[
    _node(name: 'Midterm 1', percent: 30, scorePct: 100, score: 100),
    _node(name: 'Midterm 2', percent: 30),
    _node(name: 'Exam', percent: 40),
  ],
);

/// Marked out of nothing: no final, one component, and no number to show.
GradeCourse _pe() => GradeCourse(
  code: 'EA 101',
  title: 'Physical Education',
  teacher: 'Safarbekov Osim',
  section: 'For All 1',
  controlType: 'pass',
  credits: 3,
  components: <GradeNode>[_node(name: 'Pass/Fail', percent: 100)],
);

/// 13 on the first midterm: 3.9 banked, under twenty.
GradeCourse _math101() => GradeCourse(
  code: 'MATH 101',
  title: 'Calculus',
  teacher: 'Sitamov Malik',
  section: 'For CS1',
  controlType: 'exam',
  credits: 5,
  finalRaw: 'IP (4)',
  components: <GradeNode>[
    _node(name: 'Midterm 1', percent: 30, scorePct: 13, score: 13),
    _node(name: 'Midterm 2', percent: 30),
    _node(name: 'Exam', percent: 40),
  ],
);

GradeBook _book([List<GradeCourse>? courses]) => GradeBook(
  semesters: <GradeSemester>[
    GradeSemester(
      id: 17,
      name: '2026-2027 · 1',
      isActive: true,
      courses: courses ?? <GradeCourse>[_cs107(), _cs105(), _pe()],
    ),
  ],
);

/// A semester with one course's attendance in it, so the course screen has
/// something to join against.
TimetableData _data() => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
  attendance: const <CourseAttendance>[
    CourseAttendance(
      courseCode: 'CS 105',
      courseName: 'Information technology',
      present: 20,
      absent: 6,
      total: 26,
    ),
  ],
);

Future<void> _pump(WidgetTester tester, {GradeBook? book}) async {
  await pumpUnifyWithProviders(
    tester,
    const GradesScreen(),
    repository: FakeRepository(data: _data())..marks = book ?? _book(),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('the list', () {
    testWidgets('one row per course, with the code and the name', (
      WidgetTester tester,
    ) async {
      await _pump(tester);

      expect(find.text('CS 105'), findsOneWidget);
      expect(find.text('Information technology'), findsOneWidget);
      expect(find.text('EA 101'), findsOneWidget);
    });

    testWidgets('the lecturer and the credits are not on the row', (
      WidgetTester tester,
    ) async {
      await _pump(tester);

      // They are on the course screen, a tap away. A list that carries
      // everything is a list nobody reads.
      expect(find.text('Kholiqov Odina'), findsNothing);
      expect(find.textContaining('4 credits'), findsNothing);
    });

    testWidgets('the figure is the points banked, not the mark', (
      WidgetTester tester,
    ) async {
      await _pump(tester);

      // 83 out of 100 on a 30% midterm is 25 points of the course. Both
      // numbers are true; only this one belongs against the course.
      expect(find.text('25'), findsOneWidget);
      expect(find.text('83'), findsNothing);
    });

    testWidgets('a pass/fail course gets a word, never "0 of 100"', (
      WidgetTester tester,
    ) async {
      await _pump(tester);

      expect(find.text('Pass / fail'), findsOneWidget);
      // Physical Education cannot be failed on points, so a zero against it
      // would be alarming and wrong.
      expect(find.text('0'), findsNothing);
    });

    testWidgets('every course gets a weight bar', (WidgetTester tester) async {
      await _pump(tester);
      expect(find.byType(WeightBar), findsNWidgets(3));
    });
  });

  group('a mark read here is a mark they have been told about', () {
    setUp(useInMemoryPreferences);

    testWidgets('showing the screen records what is on it', (
      WidgetTester tester,
    ) async {
      // Without this the background check comes round six hours later,
      // finds the midterm it has no record of, and announces a mark the
      // student read on this screen the same morning.
      final MarksToldStore told = MarksToldStore(SharedPreferencesAsync());
      expect(await told.isFirstRun, isTrue);

      await _pump(tester);
      await tester.pumpAndSettle();

      final Set<String> kept = await told.load();
      expect(kept, isNotEmpty);
      expect(kept, containsAll(allMarkKeys(_book())));
      expect(
        await told.isFirstRun,
        isFalse,
        reason: 'the record exists now, so the next check is a comparison',
      );
    });

    testWidgets('a tab the student never opened records nothing', (
      WidgetTester tester,
    ) async {
      // The shell keeps all five tabs alive, so this screen is built on
      // every launch whether or not anyone looks at it. A launch spent on
      // Today must not count as having read the marks.
      final MarksToldStore told = MarksToldStore(SharedPreferencesAsync());

      await pumpUnifyWithProviders(
        tester,
        const GradesScreen(visible: false),
        repository: FakeRepository(data: _data())..marks = _book(),
      );
      await tester.pumpAndSettle();

      expect(await told.load(), isEmpty);
      expect(await told.isFirstRun, isTrue);
    });

    testWidgets('a semester with nothing marked records nothing', (
      WidgetTester tester,
    ) async {
      final MarksToldStore told = MarksToldStore(SharedPreferencesAsync());

      await _pump(tester, book: _book(<GradeCourse>[_pe()]));
      await tester.pumpAndSettle();

      // Priming on an empty book would make the first real mark of the
      // semester look like it had already been announced.
      expect(await told.load(), isEmpty);
      expect(await told.isFirstRun, isTrue);
    });
  });

  group('the semester chips', () {
    testWidgets('the active semester is the one that opens', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      expect(find.text('Semester 1'), findsOneWidget);
    });

    testWidgets('a finished semester stays reachable when a new one starts', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        book: GradeBook(
          semesters: <GradeSemester>[
            GradeSemester(
              id: 16,
              name: '2025-2026 · 2',
              isActive: false,
              courses: <GradeCourse>[_cs107()],
            ),
            GradeSemester(
              id: 17,
              name: '2026-2027 · 1',
              isActive: true,
              courses: <GradeCourse>[_cs105()],
            ),
          ],
        ),
      );

      // Both chips, and the live one opens.
      expect(find.text('Semester 1'), findsOneWidget);
      expect(find.text('Semester 2'), findsOneWidget);
      expect(find.text('Information technology'), findsOneWidget);

      // The old one is still there to go back to.
      await tester.tap(find.text('Semester 1'));
      await tester.pumpAndSettle();
      expect(find.text('Fundamentals of Algorithms'), findsOneWidget);
    });

    testWidgets('a fourth-year student opens on a chip they can see', (
      WidgetTester tester,
    ) async {
      // Eight semesters is a whole degree, and the eighth chip is far off the
      // right-hand edge of a phone. The row has to arrive scrolled to it:
      // otherwise the screen opens on "Semester 1 2 3", none of them lit,
      // over a list of courses from a semester that is nowhere in sight.
      await _pump(
        tester,
        book: GradeBook(
          semesters: <GradeSemester>[
            for (int i = 1; i <= 8; i++)
              GradeSemester(
                id: i,
                name: 'S$i',
                isActive: i == 8,
                courses: <GradeCourse>[_cs105()],
              ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final double width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final Rect chip = tester.getRect(find.text('Semester 8'));
      expect(chip.left, greaterThanOrEqualTo(0));
      expect(chip.right, lessThanOrEqualTo(width));

      // And the first one has been pushed off to the left, which is the
      // proof that the row scrolled rather than simply fitting.
      expect(tester.getRect(find.text('Semester 1')).left, lessThan(0));
    });
  });

  group('the chips are one question with one answer', () {
    /// Whether the chip with this label is lit.
    bool lit(WidgetTester tester, String label) =>
        tester.widget<Text>(find.text(label)).style?.color == UColor.now;

    testWidgets('turning the filter on turns the semester off', (
      WidgetTester tester,
    ) async {
      // Reported from the phone: tapping "Needs work" looked like it did
      // nothing, because "Semester 1" stayed lit right beside it and the row
      // reads as one set of choices.
      await _pump(tester, book: _book(<GradeCourse>[_cs105(), _math101()]));
      expect(lit(tester, 'Semester 1'), isTrue);
      expect(lit(tester, 'Needs work'), isFalse);

      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();

      expect(lit(tester, 'Needs work'), isTrue);
      expect(lit(tester, 'Semester 1'), isFalse);
    });

    testWidgets('and tapping the semester brings it back', (
      WidgetTester tester,
    ) async {
      await _pump(tester, book: _book(<GradeCourse>[_cs105(), _math101()]));

      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semester 1'));
      await tester.pumpAndSettle();

      expect(lit(tester, 'Semester 1'), isTrue);
      expect(lit(tester, 'Needs work'), isFalse);
      // And the whole semester is back, not just the course under twenty.
      expect(find.text('Information technology'), findsOneWidget);
    });
  });

  group('Needs work', () {
    testWidgets('filters to the courses under twenty', (
      WidgetTester tester,
    ) async {
      // CS 107 has 30, CS 105 has 25, and a third course has 4.
      await _pump(
        tester,
        book: _book(<GradeCourse>[_cs107(), _cs105(), _math101()]),
      );
      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();

      expect(find.text('Calculus'), findsOneWidget);
      expect(find.text('Fundamentals of Algorithms'), findsNothing);
      expect(find.text('Information technology'), findsNothing);
    });

    testWidgets('tapping it again puts everything back', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        book: _book(<GradeCourse>[_cs107(), _cs105(), _math101()]),
      );
      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();

      expect(find.text('Fundamentals of Algorithms'), findsOneWidget);
    });

    testWidgets('says so when every course is fine', (
      WidgetTester tester,
    ) async {
      await _pump(tester, book: _book(<GradeCourse>[_cs107(), _cs105()]));
      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();

      expect(find.text('Nothing under 20'), findsOneWidget);
    });

    testWidgets('a pass/fail course is never "needs work"', (
      WidgetTester tester,
    ) async {
      // It scores nothing out of a hundred because it is not marked out of
      // a hundred, which is not the same as doing badly.
      await _pump(tester, book: _book(<GradeCourse>[_cs107(), _pe()]));
      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();

      expect(find.text('Physical Education'), findsNothing);
      expect(find.text('Nothing under 20'), findsOneWidget);
    });
  });

  group('what the row no longer carries', () {
    testWidgets('no ceiling line, and no study plan at the end', (
      WidgetTester tester,
    ) async {
      await _pump(tester);

      expect(find.textContaining('can still reach'), findsNothing);
      expect(find.text('Study plan'), findsNothing);
    });
  });

  group('when there is nothing to show', () {
    testWidgets('an unreachable portal says so', (WidgetTester tester) async {
      await _pump(tester, book: GradeBook.unavailable);

      expect(find.text('Marks are not available yet'), findsOneWidget);
      // Not "pull down to try again": the screen already pulls to
      // refresh, and someone who cannot reach the portal cannot fix it
      // by being told to try harder.
      expect(find.textContaining('Pull down'), findsNothing);
    });

    testWidgets('an empty semester is not the same as an absent one', (
      WidgetTester tester,
    ) async {
      await _pump(tester, book: const GradeBook());

      expect(find.text('No marks yet'), findsOneWidget);
      expect(find.text('Marks are not available yet'), findsNothing);
    });
  });

  group('the course screen', () {
    testWidgets('a tap opens it, with the lecturer and the credits', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Information technology'));
      await tester.pumpAndSettle();

      expect(find.byType(CourseGradesScreen), findsOneWidget);
      expect(find.textContaining('Kholiqov Odina'), findsOneWidget);
      expect(find.textContaining('4 credits'), findsOneWidget);
      // The teaching group the portal also sends is left out.
      expect(find.textContaining('For CS1 AI1'), findsNothing);
    });

    testWidgets('both numbers are on screen, and they are different', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Information technology'));
      await tester.pumpAndSettle();

      // The mark on its own scale...
      expect(find.text('83 / 100'), findsOneWidget);
      // ...and what it was worth to the course. Confusing these two is the
      // whole reason this screen exists.
      expect(find.text('+24.9 pts'), findsOneWidget);
    });

    testWidgets('says what is still ahead, so 25 does not read as a verdict', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Information technology'));
      await tester.pumpAndSettle();

      expect(find.textContaining('70 points are still ahead'), findsOneWidget);
      expect(find.textContaining('94.9'), findsOneWidget);
    });

    testWidgets('an unmarked component says what it is worth', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Information technology'));
      await tester.pumpAndSettle();

      expect(find.text('40 pts to play for'), findsOneWidget);
      expect(find.textContaining('not graded'), findsWidgets);
    });

    testWidgets('a marked component with no date does not claim one', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Fundamentals of Algorithms'));
      await tester.pumpAndSettle();

      // MATH 108 on the live portal is marked 100 with grade_date null, so
      // "not graded" here would be a lie and a date would be invented.
      expect(find.text('30% of the course'), findsOneWidget);
    });

    testWidgets('a pass/fail course gets no points headline at all', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Physical Education'));
      await tester.pumpAndSettle();

      expect(find.textContaining('of 100 so far'), findsNothing);
      expect(find.textContaining('still ahead'), findsNothing);
    });
  });

  group('the weight bar', () {
    testWidgets('draws one segment per component', (WidgetTester tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 300,
              child: WeightBar(components: _cs105().components),
            ),
          ),
        ),
      );

      // Three components, so three segments and two gaps.
      expect(find.byType(Expanded), findsNWidgets(5));
    });

    testWidgets('an empty course draws nothing but space', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: WeightBar(components: <GradeNode>[])),
        ),
      );

      expect(find.byType(ColoredBox), findsNothing);
      expect(tester.getSize(find.byType(WeightBar)).height, 6);
    });

    testWidgets('amber for earned, red for lost', (WidgetTester tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 300,
              child: WeightBar(components: _cs105().components),
            ),
          ),
        ),
      );

      final Iterable<ColoredBox> boxes = tester.widgetList<ColoredBox>(
        find.byType(ColoredBox),
      );
      expect(boxes.any((ColoredBox b) => b.color == UColor.now), isTrue);
      expect(
        boxes.any(
          (ColoredBox b) => b.color.r == UColor.danger.r && b.color.a < 1,
        ),
        isTrue,
      );
    });
  });
}
