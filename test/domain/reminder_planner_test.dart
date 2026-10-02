import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/reminder_planner.dart';
import 'package:unify/domain/timetable_data.dart';

// Monday 5 October 2026, inside the semester.
final DateTime kMonday = DateTime(2026, 10, 5);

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

Lesson _lesson(
  String id,
  int weekday,
  int startHour,
  int startMinute,
  String subject, {
  String? room = '204',
}) => Lesson(
  id: id,
  courseId: 'c1',
  weekday: weekday,
  start: LocalTime(startHour, startMinute),
  end: LocalTime(startHour + 1, startMinute + 20),
  subject: subject,
  room: room,
);

List<PlannedReminder> plan({
  required DateTime from,
  List<Lesson> lessons = const <Lesson>[],
  List<LessonChange> changes = const <LessonChange>[],
  List<Holiday> holidays = const <Holiday>[],
  ReminderPreferences preferences = const ReminderPreferences(),
  int days = 7,
}) => planReminders(
  course: kCourse,
  subgroup: Subgroup.all,
  data: TimetableData(
    semester: kSemester,
    holidays: holidays,
    lessons: lessons,
    changes: changes,
  ),
  from: from,
  preferences: preferences,
  days: days,
);

List<PlannedReminder> _of(List<PlannedReminder> all, ReminderKind kind) =>
    all.where((PlannedReminder r) => r.kind == kind).toList(growable: false);

void main() {
  group('before-class reminders', () {
    test('one per lesson, at the chosen lead time', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[
          _lesson('l1', DateTime.monday, 8, 0, 'Linear Algebra'),
          _lesson('l2', DateTime.monday, 9, 30, 'Data Structures'),
        ],
        days: 1,
      );

      final List<PlannedReminder> before = _of(
        planned,
        ReminderKind.beforeClass,
      );
      expect(before, hasLength(2));
      expect(before.first.at, DateTime(2026, 10, 5, 7, 50));
      expect(before.first.lesson?.subject, 'Linear Algebra');
      expect(before.last.at, DateTime(2026, 10, 5, 9, 20));
    });

    test('the lead time is honoured', () {
      for (final int minutes in <int>[5, 10, 15, 30]) {
        final List<PlannedReminder> planned = plan(
          from: DateTime(2026, 10, 5, 6),
          lessons: <Lesson>[_lesson('l1', DateTime.monday, 9, 0, 'Physics')],
          preferences: ReminderPreferences(minutesBefore: minutes),
          days: 1,
        );
        expect(
          _of(planned, ReminderKind.beforeClass).single.at,
          DateTime(2026, 10, 5, 9).subtract(Duration(minutes: minutes)),
          reason: '$minutes minutes before',
        );
      }
    });

    test('a cancelled class is never mentioned', () {
      // This is the whole reason the planner is built on resolveDay.
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[
          _lesson('l1', DateTime.monday, 8, 0, 'Linear Algebra'),
          _lesson('l2', DateTime.monday, 9, 30, 'Data Structures'),
        ],
        changes: <LessonChange>[
          LessonChange(
            id: 'ch1',
            courseId: 'c1',
            date: kMonday,
            kind: ChangeKind.cancelled,
            lessonId: 'l1',
            createdAt: DateTime(2026, 10, 4),
          ),
        ],
        days: 1,
      );

      final List<PlannedReminder> before = _of(
        planned,
        ReminderKind.beforeClass,
      );
      expect(before, hasLength(1));
      expect(before.single.lesson?.subject, 'Data Structures');
    });

    test('a moved class is reminded at its new time', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[_lesson('l1', DateTime.monday, 8, 0, 'Linear Algebra')],
        changes: <LessonChange>[
          LessonChange(
            id: 'ch1',
            courseId: 'c1',
            date: kMonday,
            kind: ChangeKind.modified,
            lessonId: 'l1',
            newStart: const LocalTime(15, 0),
            newEnd: const LocalTime(16, 20),
            createdAt: DateTime(2026, 10, 4),
          ),
        ],
        days: 1,
      );
      expect(
        _of(planned, ReminderKind.beforeClass).single.at,
        DateTime(2026, 10, 5, 14, 50),
      );
    });

    test('an extra class gets one too', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        changes: <LessonChange>[
          LessonChange(
            id: 'extra',
            courseId: 'c1',
            date: kMonday,
            kind: ChangeKind.extra,
            newStart: const LocalTime(15, 0),
            newEnd: const LocalTime(16, 20),
            newSubject: 'Operating Systems',
            createdAt: DateTime(2026, 10, 4),
          ),
        ],
        days: 1,
      );
      final PlannedReminder reminder = _of(
        planned,
        ReminderKind.beforeClass,
      ).single;
      expect(reminder.lesson?.subject, 'Operating Systems');
      expect(reminder.at, DateTime(2026, 10, 5, 14, 50));
    });

    test('a holiday means no reminders at all', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[_lesson('l1', DateTime.monday, 8, 0, 'Linear Algebra')],
        holidays: <Holiday>[
          Holiday(
            id: 'h1',
            name: 'Autumn break',
            startDate: kMonday,
            endDate: kMonday,
          ),
        ],
        days: 1,
      );
      expect(planned, isEmpty);
    });

    test('nothing already in the past is planned', () {
      // 09:00: the 08:00 lesson's reminder is long gone.
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 9),
        lessons: <Lesson>[
          _lesson('l1', DateTime.monday, 8, 0, 'Linear Algebra'),
          _lesson('l2', DateTime.monday, 11, 0, 'Data Structures'),
        ],
        days: 1,
      );
      final List<PlannedReminder> before = _of(
        planned,
        ReminderKind.beforeClass,
      );
      expect(before, hasLength(1));
      expect(before.single.lesson?.subject, 'Data Structures');
    });

    test('switched off, none are planned', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[_lesson('l1', DateTime.monday, 8, 0, 'Linear Algebra')],
        preferences: const ReminderPreferences(
          beforeClass: false,
          dailySummary: false,
        ),
        days: 1,
      );
      expect(planned, isEmpty);
    });
  });

  group('the evening summary', () {
    test('fires tonight, and is about tomorrow', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[
          _lesson('t1', DateTime.tuesday, 9, 30, 'Discrete Mathematics'),
          _lesson('t2', DateTime.tuesday, 11, 0, 'Academic English'),
        ],
        preferences: const ReminderPreferences(beforeClass: false),
        days: 1,
      );

      final PlannedReminder summary = _of(
        planned,
        ReminderKind.dailySummary,
      ).single;
      expect(summary.at, DateTime(2026, 10, 5, 20));
      expect(summary.forDate, DateTime(2026, 10, 6));
      expect(summary.classCount, 2);
      expect(summary.firstLesson?.subject, 'Discrete Mathematics');
    });

    test('the chosen time is honoured', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[_lesson('t1', DateTime.tuesday, 9, 30, 'Maths')],
        preferences: const ReminderPreferences(
          beforeClass: false,
          summaryHour: 18,
          summaryMinute: 30,
        ),
        days: 1,
      );
      expect(
        _of(planned, ReminderKind.dailySummary).single.at,
        DateTime(2026, 10, 5, 18, 30),
      );
    });

    test('nothing is said when tomorrow is empty', () {
      // Otherwise every Friday and Saturday night carries a notification that
      // tells a student nothing they want to know.
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[_lesson('m1', DateTime.monday, 8, 0, 'Maths')],
        preferences: const ReminderPreferences(beforeClass: false),
        days: 1,
      );
      expect(planned, isEmpty);
    });

    test('nothing is said when every class tomorrow is cancelled', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[_lesson('t1', DateTime.tuesday, 9, 30, 'Maths')],
        changes: <LessonChange>[
          LessonChange(
            id: 'ch1',
            courseId: 'c1',
            date: DateTime(2026, 10, 6),
            kind: ChangeKind.cancelled,
            lessonId: 't1',
            createdAt: DateTime(2026, 10, 5),
          ),
        ],
        preferences: const ReminderPreferences(beforeClass: false),
        days: 1,
      );
      expect(planned, isEmpty);
    });

    test('tonight is skipped once its time has passed', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 21),
        lessons: <Lesson>[
          _lesson('t1', DateTime.tuesday, 9, 30, 'Maths'),
          // Wednesday too, so Tuesday night actually has something to say.
          _lesson('w1', DateTime.wednesday, 9, 30, 'Physics'),
        ],
        preferences: const ReminderPreferences(beforeClass: false),
        days: 2,
      );
      // Monday's 20:00 is gone; Tuesday's, about Wednesday, is not.
      final List<PlannedReminder> summaries = _of(
        planned,
        ReminderKind.dailySummary,
      );
      expect(
        summaries.map((PlannedReminder r) => r.at),
        <DateTime>[DateTime(2026, 10, 6, 20)],
      );
      expect(summaries.single.forDate, DateTime(2026, 10, 7));
    });
  });

  group('the plan as a whole', () {
    test('covers seven days and comes back in order', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[
          for (int weekday = 1; weekday <= 5; weekday++)
            _lesson('l$weekday', weekday, 9, 0, 'Lesson $weekday'),
        ],
      );

      expect(planned, isNotEmpty);
      for (int i = 1; i < planned.length; i++) {
        expect(
          planned[i].at.isBefore(planned[i - 1].at),
          isFalse,
          reason: 'reminders must come back in the order they fire',
        );
      }
      // Nothing beyond the window.
      expect(
        planned.every(
          (PlannedReminder r) => r.at.isBefore(DateTime(2026, 10, 12, 6)),
        ),
        isTrue,
      );
    });

    test('ids are stable, so re-planning replaces rather than duplicates', () {
      List<PlannedReminder> once() => plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[
          _lesson('l1', DateTime.monday, 8, 0, 'Linear Algebra'),
          _lesson('t1', DateTime.tuesday, 9, 30, 'Maths'),
        ],
      );

      expect(
        once().map((PlannedReminder r) => r.id),
        once().map((PlannedReminder r) => r.id),
      );
    });

    test('every reminder has its own id', () {
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[
          for (int weekday = 1; weekday <= 6; weekday++) ...<Lesson>[
            _lesson('a$weekday', weekday, 8, 0, 'First'),
            _lesson('b$weekday', weekday, 11, 0, 'Second'),
          ],
        ],
      );
      final Set<int> ids = planned.map((PlannedReminder r) => r.id).toSet();
      expect(ids, hasLength(planned.length));
    });

    test('ids fit in a signed 32-bit integer', () {
      // Android notification ids are signed 32-bit; a larger value is silently
      // truncated, which would make two reminders collide.
      final List<PlannedReminder> planned = plan(
        from: DateTime(2026, 10, 5, 6),
        lessons: <Lesson>[
          for (int weekday = 1; weekday <= 6; weekday++)
            _lesson('l$weekday', weekday, 9, 0, 'Lesson'),
        ],
      );
      for (final PlannedReminder reminder in planned) {
        expect(reminder.id, greaterThanOrEqualTo(0));
        expect(reminder.id, lessThanOrEqualTo(0x7FFFFFFF));
      }
    });
  });
}
