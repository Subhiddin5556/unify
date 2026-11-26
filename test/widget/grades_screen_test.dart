import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/grades/course_screen.dart';
import 'package:unify/features/grades/grades_screen.dart';
import 'package:unify/features/grades/weight_bar.dart';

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

  group('the ceiling line', () {
    testWidgets('appears on a course that has lost marks', (
      WidgetTester tester,
    ) async {
      await _pump(tester, book: _book(<GradeCourse>[_cs105()]));

      // 24.9 banked and 5.1 gone, so 94.9 is the best it can still finish on.
      expect(find.textContaining('can still reach'), findsOneWidget);
      expect(find.textContaining('94.9'), findsOneWidget);
    });

    testWidgets('stays away from a course that has lost nothing', (
      WidgetTester tester,
    ) async {
      await _pump(tester, book: _book(<GradeCourse>[_cs107()]));

      // Full marks so far: it can still reach 100, which saying nothing
      // already implies.
      expect(find.textContaining('can still reach'), findsNothing);
    });
  });

  group('the order', () {
    testWidgets('opens in the portal\'s order, not sorted', (
      WidgetTester tester,
    ) async {
      await _pump(tester);

      final double first = tester.getTopLeft(find.text('CS 107')).dy;
      final double second = tester.getTopLeft(find.text('CS 105')).dy;
      expect(first, lessThan(second));
    });

    testWidgets('Needs work puts the lowest ceiling at the top', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();

      // CS 105 can reach 94.9, CS 107 still 100, and the pass/fail course
      // has no ceiling to speak of so it goes last.
      final double lost = tester.getTopLeft(find.text('CS 105')).dy;
      final double clean = tester.getTopLeft(find.text('CS 107')).dy;
      final double pass = tester.getTopLeft(find.text('EA 101')).dy;
      expect(lost, lessThan(clean));
      expect(clean, lessThan(pass));
    });

    testWidgets('and A–Z puts it back', (WidgetTester tester) async {
      await _pump(tester);
      await tester.tap(find.text('Needs work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A–Z'));
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.text('CS 107')).dy,
        lessThan(tester.getTopLeft(find.text('CS 105')).dy),
      );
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
