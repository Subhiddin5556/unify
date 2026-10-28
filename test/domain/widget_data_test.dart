import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/services/widget/widget_data.dart';

final Semester kSemester = Semester(
  id: 's1',
  name: 'Autumn',
  startDate: DateTime(2026, 9),
  endDate: DateTime(2026, 12, 20),
);

/// Monday 5 October 2026 is the day every case here is set on, so a weekday
/// is enough to place a lesson.
DatedLesson _lesson(
  String code,
  int weekday,
  int hour,
  String subject, {
  bool isCancelled = false,
}) => DatedLesson(
  date: DateTime(2026, 10, 4 + weekday),
  start: LocalTime(hour, 0),
  end: LocalTime(hour + 1, 20),
  subject: subject,
  courseCode: code,
  room: '204',
  isCancelled: isCancelled,
);

WidgetData build({
  required DateTime now,
  List<DatedLesson> lessons = const <DatedLesson>[],
}) => buildWidgetData(
  data: TimetableData(semester: kSemester, dated: lessons),
  now: now,
  describe: (ResolvedLesson lesson) =>
      '${lesson.room} · ${lesson.start.format()}',
  emptyMessage: 'Nothing coming up',
);

void main() {
  test('a running class comes first, marked as now', () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 8, 30),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
    );

    expect(data.entries.first.subject, 'Linear Algebra');
    expect(data.entries.first.isNow, isTrue);
    expect(data.entries.first.detail, '204 · 08:00');
    expect(data.entries[1].isNow, isFalse);
  });

  test('between classes, only what is still to come', () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 10),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
    );

    expect(data.entries, hasLength(1));
    expect(data.entries.single.subject, 'Data Structures');
    expect(data.entries.single.isNow, isFalse);
  });

  test('at most three, because that is what the medium widget fits', () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 6),
      lessons: <DatedLesson>[
        for (int hour = 8; hour <= 16; hour += 2)
          _lesson('l$hour', DateTime.monday, hour, 'Lesson $hour'),
      ],
    );
    expect(data.entries, hasLength(WidgetData.maxEntries));
  });

  test('a cancelled class is never shown', () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 6),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra', isCancelled: true),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
    );
    expect(data.entries.map((WidgetEntry e) => e.subject), <String>[
      'Data Structures',
    ]);
  });

  test("once today is done, it shows tomorrow's first class", () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 20),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('t1', DateTime.tuesday, 9, 'Discrete Mathematics'),
      ],
    );

    expect(data.entries, hasLength(1));
    expect(data.entries.single.subject, 'Discrete Mathematics');
    expect(data.entries.single.isTomorrow, isTrue);
  });

  test('with nothing today and nothing tomorrow, it says so', () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 10, 20),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
      ],
    );

    expect(data.isEmpty, isTrue);
    expect(data.emptyMessage, 'Nothing coming up');
  });
}
