import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/chips.dart';
import 'package:unify/design/components/lesson_row.dart';
import 'package:unify/design/icons.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/domain/models.dart';

import '../support/unify_test_app.dart';

/// What a lesson row says, and what it leaves out.
///
/// Reported from the phone: the rows "don't look good". They were putting the
/// lesson type between the room and the teacher, so on a real phone the line
/// read "Room 204 · Lecture · Dr. Elena V…" — the type survived and the name,
/// which is the part you actually want, did not.
///
/// The room then arrived as the portal writes it — `412 MATHS 2` — which is
/// the lab's name and its number run together and reads as neither. A row
/// says `ROOM 412`; the hero card, which has the space, adds the name.
ResolvedLesson _lesson({
  String subject = 'Linear Algebra',
  String? room = '204',
  String? teacher = 'Dr. Elena Vasquez',
  LessonType type = LessonType.lecture,
  AttendanceStatus status = AttendanceStatus.notMarked,
}) => ResolvedLesson(
  key: 'l1',
  date: DateTime(2026, 10, 5),
  start: const LocalTime(8, 0),
  end: const LocalTime(9, 20),
  subject: subject,
  type: type,
  room: room,
  teacher: teacher,
  attendance: AttendanceMark(status: status),
);

Future<void> _pump(WidgetTester tester, ResolvedLesson lesson) =>
    pumpUnify(tester, Align(child: ULessonRow(lesson: lesson)));

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('shows where, then who, and nothing between them', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _lesson());

    expect(find.text('ROOM 204 · Dr. Elena Vasquez'), findsOneWidget);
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

    // No number on the front of it, so no word in front of that: "Room Lab
    // 3" is how nobody speaks.
    expect(find.text('LAB 3 · Dr. Elena Vasquez'), findsOneWidget);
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

    final Finder detail = find.text('ROOM 412 · Hasanov Muhammadfiruz');
    expect(detail, findsOneWidget);

    // Rendered, not merely present: a RenderParagraph that had to ellipsise
    // would report overflow here.
    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
      detail,
    );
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

    expect(find.text('ROOM 204'), findsOneWidget);
  });

  group('how a room is written', () {
    // The ten rooms a live timetable actually uses, read off the portal.
    test('the number comes off the front, the name stays behind it', () {
      const Map<String, (String, String?)> rooms = <String, (String, String?)>{
        '402 PHYS': ('402', 'PHYS'),
        '403 CS 1': ('403', 'CS 1'),
        '413 CS LAB 1': ('413', 'CS LAB 1'),
        '204': ('204', null),
        '12B LAB': ('12B', 'LAB'),
        'SPORTS HALL': ('', 'SPORTS HALL'),
        'Lab 3': ('', 'Lab 3'),
      };

      rooms.forEach((String raw, (String, String?) want) {
        final ({String number, String? name}) got = splitRoom(raw);
        expect(got.number, want.$1, reason: raw);
        expect(got.name, want.$2, reason: raw);
      });
    });
  });

  group('the register, in the corner', () {
    testWidgets('a tick for present, drawn quietly', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _lesson(status: AttendanceStatus.present));

      final Icon mark = tester.widget<Icon>(find.byIcon(UIcons.check));
      expect(
        mark.color,
        UColor.textSecondary,
        reason: 'being where you should be is the ordinary case',
      );
    });

    testWidgets('a cross in danger for absent — the one state worth a colour', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _lesson(status: AttendanceStatus.absent));

      expect(
        tester.widget<Icon>(find.byIcon(UIcons.close)).color,
        UColor.danger,
      );
    });

    testWidgets('a clock for late and a dash for excused, uncoloured', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _lesson(status: AttendanceStatus.late));
      expect(
        tester.widget<Icon>(find.byIcon(UIcons.late)).color,
        UColor.textSecondary,
      );

      await _pump(tester, _lesson(status: AttendanceStatus.excused));
      expect(
        tester.widget<Icon>(find.byIcon(UIcons.excused)).color,
        UColor.textTertiary,
      );
    });

    testWidgets('nothing at all for a lesson nobody has marked', (
      WidgetTester tester,
    ) async {
      // Most of a semester, most of the time. It must not look like a problem.
      await _pump(tester, _lesson());

      expect(find.byIcon(UIcons.check), findsNothing);
      expect(find.byIcon(UIcons.close), findsNothing);
      expect(find.byIcon(UIcons.late), findsNothing);
      expect(find.byIcon(UIcons.excused), findsNothing);
    });

    testWidgets(
      'the row keeps its width either way, so a week does not reflow',
      (WidgetTester tester) async {
        await _pump(tester, _lesson(status: AttendanceStatus.present));
        final double marked = tester.getSize(find.byType(ULessonRow)).width;

        await _pump(tester, _lesson());
        expect(tester.getSize(find.byType(ULessonRow)).width, marked);
      },
    );

    testWidgets('a screen reader is told which state it is', (
      WidgetTester tester,
    ) async {
      // Disposed here rather than in a tearDown, which runs after the
      // framework's own end-of-test check and so fails it.
      final SemanticsHandle semantics = tester.ensureSemantics();

      await _pump(tester, _lesson(status: AttendanceStatus.absent));
      expect(find.bySemanticsLabel('Absent'), findsOneWidget);

      semantics.dispose();
    });
  });
}
