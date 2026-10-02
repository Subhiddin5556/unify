import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/services/widget/widget_data.dart';

final Course kCourse = Course(
  id: 'c1',
  shortName: 'CS-2A',
  title: 'Computer Science · Year 2 · Group A',
  updatedAt: DateTime(2026, 9),
);

final Semester kSemester = Semester(
  id: 's1',
  name: 'Autumn',
  startDate: DateTime(2026, 9),
  endDate: DateTime(2026, 12, 20),
);

Lesson _lesson(String id, int weekday, int hour, String subject) => Lesson(
  id: id,
  courseId: 'c1',
  weekday: weekday,
  start: LocalTime(hour, 0),
  end: LocalTime(hour + 1, 20),
  subject: subject,
  room: '204',
);

WidgetData build({
  required DateTime now,
  List<Lesson> lessons = const <Lesson>[],
  List<LessonChange> changes = const <LessonChange>[],
}) => buildWidgetData(
  course: kCourse,
  subgroup: Subgroup.all,
  data: TimetableData(
    semester: kSemester,
    lessons: lessons,
    changes: changes,
  ),
  now: now,
  describe: (ResolvedLesson lesson) =>
      '${lesson.room} · ${lesson.start.format()}',
  emptyMessage: 'Nothing coming up',
);

void main() {
  test('a running class comes first, marked as now', () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 8, 30),
      lessons: <Lesson>[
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
      lessons: <Lesson>[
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
      lessons: <Lesson>[
        for (int hour = 8; hour <= 16; hour += 2)
          _lesson('l$hour', DateTime.monday, hour, 'Lesson $hour'),
      ],
    );
    expect(data.entries, hasLength(WidgetData.maxEntries));
  });

  test('a cancelled class is never shown', () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 6),
      lessons: <Lesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
      changes: <LessonChange>[
        LessonChange(
          id: 'ch1',
          courseId: 'c1',
          date: DateTime(2026, 10, 5),
          kind: ChangeKind.cancelled,
          lessonId: 'l1',
          createdAt: DateTime(2026, 10, 4),
        ),
      ],
    );
    expect(
      data.entries.map((WidgetEntry e) => e.subject),
      <String>['Data Structures'],
    );
  });

  test("once today is done, it shows tomorrow's first class", () {
    final WidgetData data = build(
      now: DateTime(2026, 10, 5, 20),
      lessons: <Lesson>[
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
      lessons: <Lesson>[_lesson('l1', DateTime.monday, 8, 'Linear Algebra')],
    );

    expect(data.isEmpty, isTrue);
    expect(data.emptyMessage, 'Nothing coming up');
  });
}
