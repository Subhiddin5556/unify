import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/chips.dart';
import 'package:unify/design/components/lesson_row.dart';
import 'package:unify/domain/models.dart';

import '../support/unify_test_app.dart';

/// What a lesson row says, and what it leaves out.
///
/// Reported from the phone: the rows "don't look good". They were putting the
/// lesson type between the room and the teacher, so on a real phone the line
/// read "Room 204 · Lecture · Dr. Elena V…" — the type survived and the name,
/// which is the part you actually want, did not.
ResolvedLesson _lesson({
  String subject = 'Linear Algebra',
  String? room = '204',
  String? teacher = 'Dr. Elena Vasquez',
  LessonType type = LessonType.lecture,
}) => ResolvedLesson(
  key: 'l1',
  date: DateTime(2026, 10, 5),
  start: const LocalTime(8, 0),
  end: const LocalTime(9, 20),
  subject: subject,
  type: type,
  room: room,
  teacher: teacher,
);

Future<void> _pump(WidgetTester tester, ResolvedLesson lesson) =>
    pumpUnify(tester, Align(child: ULessonRow(lesson: lesson)));

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('shows where, then who, and nothing between them', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _lesson());

    expect(find.text('Room 204 · Dr. Elena Vasquez'), findsOneWidget);
  });

  testWidgets('a lecture earns no chip, because nearly every row is one', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _lesson());

    expect(find.byType(UChip), findsNothing);
    expect(find.text('Lecture'), findsNothing);
  });

  testWidgets('anything that is not a lecture does', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _lesson(type: LessonType.lab, room: 'Lab 3'));

    expect(find.text('Lab 3 · Dr. Elena Vasquez'), findsOneWidget);
    expect(find.widgetWithText(UChip, 'Lab'), findsOneWidget);
  });

  testWidgets('a long teacher name is not truncated away by the type', (
    WidgetTester tester,
  ) async {
    // The real timetable this was built for has names this long in rooms with
    // names this long, which is where the old line gave up.
    await _pump(
      tester,
      _lesson(room: '412 MATHS 2', teacher: 'Hasanov Muhammadfiruz'),
    );

    final Finder detail = find.text('412 MATHS 2 · Hasanov Muhammadfiruz');
    expect(detail, findsOneWidget);

    // Rendered, not merely present: a RenderParagraph that had to ellipsise
    // would report overflow here.
    final RenderParagraph paragraph =
        tester.renderObject<RenderParagraph>(detail);
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: 'the whole line must fit on a 390pt phone',
    );
  });

  testWidgets('a room with no teacher still reads as one fact', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _lesson(teacher: null));

    expect(find.text('Room 204'), findsOneWidget);
  });
}
