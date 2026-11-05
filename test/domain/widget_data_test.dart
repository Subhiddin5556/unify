import 'dart:convert';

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
  String? room = '204',
  LessonType type = LessonType.lecture,
}) => DatedLesson(
  date: DateTime(2026, 10, 4 + weekday),
  start: LocalTime(hour, 0),
  end: LocalTime(hour + 1, 20),
  subject: subject,
  courseCode: code,
  room: room,
  type: type,
  isCancelled: isCancelled,
);

const WidgetWords _words = WidgetWords(
  now: 'Now',
  next: 'Next',
  then: 'Then',
  today: 'Today',
  tomorrow: 'Tomorrow',
  minutesLeftOne: '1 min left',
  minutesLeftMany: '%d min left',
  minutesShort: 'min',
  endingNow: 'Ending now',
  untilTime: 'until %s',
  firstLessonOne: 'First lesson in 1 min',
  firstLessonMany: 'First lesson in %d min',
  firstLessonAt: 'First lesson at %s',
  breakOne: 'Break \u00b7 1 min',
  breakMany: 'Break \u00b7 %d min',
  nextUp: 'Next: %s',
  doneForToday: 'Done for today',
  noLessonsToday: 'No lessons today',
  nothingComing: 'Nothing coming up',
);

WidgetSnapshot build({
  required DateTime now,
  List<DatedLesson> lessons = const <DatedLesson>[],
  int horizonDays = WidgetSnapshot.horizonDays,
}) => buildWidgetSnapshot(
  data: TimetableData(semester: kSemester, dated: lessons),
  now: now,
  words: _words,
  describeRoom: (ResolvedLesson lesson) =>
      lesson.room == null ? null : 'Room ${lesson.room}',
  kindOf: (ResolvedLesson lesson) =>
      lesson.type == LessonType.lecture ? null : lesson.type.name,
  dayLabel: (DateTime date) => const <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ][date.weekday - 1],
  accentOf: (ResolvedLesson lesson) => 0xFFFFB547,
  horizonDays: horizonDays,
);

List<String> _subjects(WidgetSnapshot snapshot) => <String>[
  for (final WidgetLesson lesson in snapshot.lessons) lesson.subject,
];

void main() {
  test('the running class comes first, so the countdown has a subject', () {
    final WidgetSnapshot snapshot = build(
      now: DateTime(2026, 10, 5, 8, 30),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
    );

    expect(_subjects(snapshot), <String>['Linear Algebra', 'Data Structures']);
    final WidgetLesson first = snapshot.lessons.first;
    expect(first.startText, '08:00');
    expect(first.endText, '09:20');
    expect(first.room, 'Room 204');
    expect(
      DateTime.fromMillisecondsSinceEpoch(first.startsAt),
      DateTime(2026, 10, 5, 8),
    );
    expect(
      DateTime.fromMillisecondsSinceEpoch(first.endsAt),
      DateTime(2026, 10, 5, 9, 20),
    );
  });

  test("the day's finished lessons are published too", () {
    // The Today's Lessons widget draws the whole day and dims what is behind
    // you, so a payload that dropped the morning would make it disappear off
    // the home screen one lesson at a time. The Current Lesson widget ignores
    // them, except to tell "nothing has started yet" from "the day is over".
    final WidgetSnapshot snapshot = build(
      // 09:20 is the exact minute the first lesson ends, which is the one
      // minute the app and the widget could disagree about.
      now: DateTime(2026, 10, 5, 9, 20),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
    );

    expect(_subjects(snapshot), <String>['Linear Algebra', 'Data Structures']);
  });

  test('a day that is entirely over is still published in full', () {
    final WidgetSnapshot snapshot = build(
      now: DateTime(2026, 10, 5, 23, 59),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
    );

    expect(_subjects(snapshot), <String>['Linear Algebra', 'Data Structures']);
  });

  test('yesterday is not, however early it is', () {
    // The window opens at midnight this morning. A lesson that finished
    // yesterday is behind the whole widget, not behind part of the day.
    final WidgetSnapshot snapshot = build(
      now: DateTime(2026, 10, 6, 0, 30),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        _lesson('t1', DateTime.tuesday, 9, 'Physics'),
      ],
    );

    expect(_subjects(snapshot), <String>['Physics']);
  });

  test('a cancelled class is never published', () {
    final WidgetSnapshot snapshot = build(
      now: DateTime(2026, 10, 5, 6),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra', isCancelled: true),
        _lesson('l2', DateTime.monday, 11, 'Data Structures'),
      ],
    );

    expect(_subjects(snapshot), <String>['Data Structures']);
  });

  test('the week ahead, in the order it happens', () {
    final WidgetSnapshot snapshot = build(
      now: DateTime(2026, 10, 5, 20),
      lessons: <DatedLesson>[
        _lesson('t2', DateTime.tuesday, 11, 'Physics'),
        _lesson('t1', DateTime.tuesday, 9, 'Discrete Mathematics'),
        _lesson('w1', DateTime.wednesday, 8, 'Culturology'),
      ],
    );

    expect(_subjects(snapshot), <String>[
      'Discrete Mathematics',
      'Physics',
      'Culturology',
    ]);
    // The weekday is published per lesson, so the native side can say "Wed"
    // without a calendar of its own.
    expect(snapshot.lessons.last.dayLabel, 'Wed');
  });

  test('seven days, and not the eighth', () {
    final WidgetSnapshot snapshot = build(
      now: DateTime(2026, 10, 5, 7),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        // Monday again, a week later: outside the window by one day.
        DatedLesson(
          date: DateTime(2026, 10, 12),
          start: const LocalTime(8, 0),
          end: const LocalTime(9, 20),
          subject: 'Next Monday',
        ),
      ],
    );

    expect(_subjects(snapshot), <String>['Linear Algebra']);
  });

  test('nothing in the window at all', () {
    final WidgetSnapshot snapshot = build(
      // The Saturday after. Monday's lesson is five days behind the window's
      // own start, which is this morning.
      now: DateTime(2026, 10, 10, 20),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
      ],
    );

    expect(snapshot.isEmpty, isTrue);
    // The words still go over: the native side has nothing else to say it with.
    expect(snapshot.words.nothingComing, 'Nothing coming up');
  });

  test(
    'the kind of lesson is published when it is not an ordinary lecture',
    () {
      final WidgetSnapshot snapshot = build(
        now: DateTime(2026, 10, 5, 7),
        lessons: <DatedLesson>[
          _lesson('l1', DateTime.monday, 8, 'Chemistry', type: LessonType.lab),
        ],
      );

      expect(snapshot.lessons.single.kind, 'lab');
    },
  );

  test('a room the portal did not send is left out rather than faked', () {
    final WidgetSnapshot snapshot = build(
      now: DateTime(2026, 10, 5, 7),
      lessons: <DatedLesson>[
        _lesson('l1', DateTime.monday, 8, 'Linear Algebra', room: null),
      ],
    );

    expect(snapshot.lessons.single.room, isNull);
    expect(
      jsonDecode(jsonEncode(snapshot.toJson())),
      isA<Map<String, Object?>>(),
    );
  });

  test(
    'an empty week is a publishable payload, which is what a sign-out sends',
    () {
      // `ReminderSync` publishes this when nobody is signed in. It has to carry
      // the words — they are all the widgets have left to say — and it has to
      // have no lessons in it, because the point of sending it is that the home
      // screen stops showing the last student's timetable.
      const WidgetSnapshot empty = WidgetSnapshot(
        lessons: <WidgetLesson>[],
        words: _words,
        generatedAt: 0,
      );

      expect(empty.isEmpty, isTrue);
      final Map<String, Object?> json = empty.toJson();
      expect(json['lessons'], isEmpty);
      expect(
        (json['words']! as Map<String, Object?>)['nothingComing'],
        'Nothing coming up',
      );
    },
  );

  group('the payload', () {
    test('carries its version, and the moment it was made', () {
      final DateTime now = DateTime(2026, 10, 5, 8, 30);
      final Map<String, Object?> json = build(
        now: now,
        lessons: <DatedLesson>[
          _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        ],
      ).toJson();

      expect(json['v'], WidgetSnapshot.version);
      expect(json['generatedAt'], now.millisecondsSinceEpoch);
    });

    test('is json, and survives a round trip', () {
      final Map<String, Object?> json = build(
        now: DateTime(2026, 10, 5, 8, 30),
        lessons: <DatedLesson>[
          _lesson('l1', DateTime.monday, 8, 'Linear Algebra'),
        ],
      ).toJson();

      final Map<String, Object?> decoded =
          jsonDecode(jsonEncode(json)) as Map<String, Object?>;
      final List<Object?> lessons = decoded['lessons']! as List<Object?>;
      final Map<String, Object?> first = lessons.first! as Map<String, Object?>;

      expect(first['subject'], 'Linear Algebra');
      expect(first['start'], isA<int>());
      expect(first['accent'], isA<int>());
      expect((decoded['words']! as Map<String, Object?>)['now'], 'Now');
    });
  });
}
