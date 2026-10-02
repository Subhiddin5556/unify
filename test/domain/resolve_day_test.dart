import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/resolve_day.dart';
import 'package:unify/domain/timetable_data.dart';

// A semester starting Wednesday 2 September 2026. Week 1 is 31 Aug – 6 Sep,
// so Monday 7 September is week 2 (even) and Monday 14 September is week 3 (odd).
final Semester kSemester = Semester(
  id: 's1',
  name: 'Autumn 2026',
  startDate: DateTime(2026, 9, 2),
  endDate: DateTime(2026, 12, 20),
);

final Course kCourse = Course(
  id: 'c1',
  shortName: 'CS-2A',
  title: 'Computer Science · Year 2 · Group A',
  hasSubgroups: true,
  updatedAt: DateTime(2026, 9),
);

final DateTime kOddMonday = DateTime(2026, 9, 14); // week 3
final DateTime kEvenMonday = DateTime(2026, 9, 7); // week 2

Lesson lesson({
  required String id,
  int weekday = DateTime.monday,
  String subject = 'Linear Algebra',
  LocalTime start = const LocalTime(8, 0),
  LocalTime end = const LocalTime(9, 20),
  String? room = '204',
  String? teacher = 'Dr. Elena Vasquez',
  WeekParity week = WeekParity.all,
  int subgroup = Subgroup.all,
}) => Lesson(
  id: id,
  courseId: kCourse.id,
  weekday: weekday,
  start: start,
  end: end,
  subject: subject,
  room: room,
  teacher: teacher,
  week: week,
  subgroup: subgroup,
);

ResolvedDay resolve({
  required DateTime date,
  List<Lesson> lessons = const <Lesson>[],
  List<LessonChange> changes = const <LessonChange>[],
  List<Holiday> holidays = const <Holiday>[],
  Semester? semester,
  int subgroup = Subgroup.all,
  bool withSemester = true,
}) => resolveDay(
  course: kCourse,
  subgroup: subgroup,
  date: date,
  data: TimetableData(
    semester: withSemester ? (semester ?? kSemester) : null,
    holidays: holidays,
    lessons: lessons,
    changes: changes,
  ),
);

void main() {
  group('weekly lessons', () {
    test('only the lessons for that weekday show', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[
          lesson(id: 'mon'),
          lesson(id: 'tue', weekday: DateTime.tuesday, subject: 'Physics'),
        ],
      );
      expect(day.lessons.map((ResolvedLesson l) => l.subject), <String>[
        'Linear Algebra',
      ]);
    });

    test('lessons come back in the order the day happens', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[
          lesson(
            id: 'late',
            subject: 'Operating Systems',
            start: const LocalTime(13, 0),
            end: const LocalTime(14, 20),
          ),
          lesson(id: 'early'),
          lesson(
            id: 'middle',
            subject: 'Data Structures',
            start: const LocalTime(9, 30),
            end: const LocalTime(10, 50),
          ),
        ],
      );
      expect(day.lessons.map((ResolvedLesson l) => l.subject), <String>[
        'Linear Algebra',
        'Data Structures',
        'Operating Systems',
      ]);
    });

    test('lessons for another course are never shown', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[
          lesson(id: 'ours'),
          const Lesson(
            id: 'theirs',
            courseId: 'other-course',
            weekday: DateTime.monday,
            start: LocalTime(10, 0),
            end: LocalTime(11, 20),
            subject: 'Someone else’s class',
          ),
        ],
      );
      expect(day.lessons, hasLength(1));
      expect(day.lessons.single.subject, 'Linear Algebra');
    });
  });

  group('odd and even weeks', () {
    test('an odd-week lesson shows only in odd weeks', () {
      final List<Lesson> lessons = <Lesson>[
        lesson(id: 'odd', subject: 'Research Methods', week: WeekParity.odd),
      ];
      expect(resolve(date: kOddMonday, lessons: lessons).lessons, hasLength(1));
      expect(resolve(date: kEvenMonday, lessons: lessons).lessons, isEmpty);
    });

    test('an even-week lesson shows only in even weeks', () {
      final List<Lesson> lessons = <Lesson>[
        lesson(id: 'even', subject: 'Seminar', week: WeekParity.even),
      ];
      expect(resolve(date: kEvenMonday, lessons: lessons).lessons, hasLength(1));
      expect(resolve(date: kOddMonday, lessons: lessons).lessons, isEmpty);
    });

    test('with no semester, parity cannot be known so nothing is hidden', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        withSemester: false,
        lessons: <Lesson>[
          lesson(id: 'odd', week: WeekParity.odd),
          lesson(id: 'even', subject: 'Seminar', week: WeekParity.even),
        ],
      );
      // Nothing anchors odd and even, so both show rather than one silently
      // vanishing — a student seeing a spare lesson is far better than a
      // student missing one.
      expect(day.lessons, hasLength(2));
      expect(day.oddWeek, isNull);
      expect(day.weekNumber, isNull);
    });

    test('the day reports its week number and parity', () {
      final ResolvedDay day = resolve(date: kOddMonday);
      expect(day.weekNumber, 3);
      expect(day.oddWeek, isTrue);
    });
  });

  group('subgroups', () {
    test('a whole-group lesson belongs to everyone', () {
      for (final int subgroup in <int>[Subgroup.all, 1, 2]) {
        expect(
          resolve(
            date: kOddMonday,
            lessons: <Lesson>[lesson(id: 'all')],
            subgroup: subgroup,
          ).lessons,
          hasLength(1),
          reason: 'subgroup $subgroup',
        );
      }
    });

    test('Subgroup.every shows all of them, for the admin editor', () {
      // Resolving as "all" shows only whole-group lessons, which would hide
      // every split lab from the person whose job is to edit them.
      final List<Lesson> lessons = <Lesson>[
        lesson(id: 'shared', subject: 'Lecture'),
        lesson(id: 'lab1', subject: 'Lab A', subgroup: 1),
        lesson(id: 'lab2', subject: 'Lab B', subgroup: 2),
      ];
      expect(
        resolve(date: kOddMonday, lessons: lessons)
            .lessons,
        hasLength(1),
      );
      expect(
        resolve(date: kOddMonday, lessons: lessons, subgroup: Subgroup.every)
            .lessons,
        hasLength(3),
      );
    });

    test('a subgroup lesson is only for that subgroup', () {
      final List<Lesson> lessons = <Lesson>[
        lesson(id: 'lab1', subject: 'Lab A', subgroup: 1),
        lesson(id: 'lab2', subject: 'Lab B', subgroup: 2),
      ];
      expect(
        resolve(date: kOddMonday, lessons: lessons, subgroup: 1)
            .lessons
            .single
            .subject,
        'Lab A',
      );
      expect(
        resolve(date: kOddMonday, lessons: lessons, subgroup: 2)
            .lessons
            .single
            .subject,
        'Lab B',
      );
    });
  });

  group('one-day changes', () {
    LessonChange change({
      required ChangeKind kind,
      String? lessonId,
      DateTime? date,
      LocalTime? newStart,
      LocalTime? newEnd,
      String? newRoom,
      String? newTeacher,
      String? newSubject,
      String? note,
      int subgroup = Subgroup.all,
    }) => LessonChange(
      id: 'ch-${kind.name}',
      courseId: kCourse.id,
      date: date ?? kOddMonday,
      kind: kind,
      lessonId: lessonId,
      newStart: newStart,
      newEnd: newEnd,
      newRoom: newRoom,
      newTeacher: newTeacher,
      newSubject: newSubject,
      note: note,
      subgroup: subgroup,
      createdAt: DateTime(2026, 9, 10),
    );

    test('a cancelled lesson stays in the day, marked', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[lesson(id: 'l1')],
        changes: <LessonChange>[
          change(
            kind: ChangeKind.cancelled,
            lessonId: 'l1',
            note: 'Prof. Holt is away.',
          ),
        ],
      );
      // It must not disappear — a student needs to see that it was cancelled.
      expect(day.lessons, hasLength(1));
      expect(day.lessons.single.isCancelled, isTrue);
      expect(day.lessons.single.note, 'Prof. Holt is away.');
      // But it does not count as a class you have to attend.
      expect(day.activeCount, 0);
    });

    test('a modified lesson shows the new values and remembers the old', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[lesson(id: 'l1')],
        changes: <LessonChange>[
          change(kind: ChangeKind.modified, lessonId: 'l1', newRoom: '311'),
        ],
      );
      final ResolvedLesson moved = day.lessons.single;
      expect(moved.room, '311');
      expect(moved.previousRoom, '204');
      expect(moved.isModified, isTrue);
      // Untouched fields keep their weekly values.
      expect(moved.teacher, 'Dr. Elena Vasquez');
      expect(moved.previousTeacher, isNull);
    });

    test('a moved lesson reports its old time and re-sorts', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[
          lesson(id: 'first'),
          lesson(
            id: 'second',
            subject: 'Data Structures',
            start: const LocalTime(9, 30),
            end: const LocalTime(10, 50),
          ),
        ],
        changes: <LessonChange>[
          change(
            kind: ChangeKind.modified,
            lessonId: 'first',
            newStart: const LocalTime(15, 0),
            newEnd: const LocalTime(16, 20),
          ),
        ],
      );
      expect(day.lessons.map((ResolvedLesson l) => l.subject), <String>[
        'Data Structures',
        'Linear Algebra',
      ]);
      final ResolvedLesson moved = day.lessons.last;
      expect(moved.timeChanged, isTrue);
      expect(moved.previousStart, const LocalTime(8, 0));
    });

    test('an extra lesson is added', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[lesson(id: 'l1')],
        changes: <LessonChange>[
          change(
            kind: ChangeKind.extra,
            newStart: const LocalTime(15, 0),
            newEnd: const LocalTime(16, 20),
            newSubject: 'Operating Systems',
            newRoom: '312',
            note: 'Catch-up before the midterm.',
          ),
        ],
      );
      expect(day.lessons, hasLength(2));
      final ResolvedLesson added = day.lessons.last;
      expect(added.isExtra, isTrue);
      expect(added.subject, 'Operating Systems');
      expect(added.room, '312');
      expect(added.source, isNull);
    });

    test('an extra lesson respects subgroups', () {
      final List<LessonChange> changes = <LessonChange>[
        change(
          kind: ChangeKind.extra,
          newStart: const LocalTime(15, 0),
          newEnd: const LocalTime(16, 20),
          newSubject: 'Lab catch-up',
          subgroup: 2,
        ),
      ];
      expect(resolve(date: kOddMonday, changes: changes, subgroup: 1).lessons, isEmpty);
      expect(resolve(date: kOddMonday, changes: changes, subgroup: 2).lessons, hasLength(1));
    });

    test('a change only applies to its own date', () {
      final ResolvedDay otherWeek = resolve(
        date: DateTime(2026, 9, 21),
        lessons: <Lesson>[lesson(id: 'l1')],
        changes: <LessonChange>[
          change(kind: ChangeKind.cancelled, lessonId: 'l1'),
        ],
      );
      expect(otherWeek.lessons.single.isCancelled, isFalse);
    });

    test('a change pointing at a lesson that no longer exists is ignored', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[lesson(id: 'l1')],
        changes: <LessonChange>[
          change(kind: ChangeKind.cancelled, lessonId: 'deleted-lesson'),
        ],
      );
      expect(day.lessons, hasLength(1));
      expect(day.lessons.single.isCancelled, isFalse);
    });
  });

  group('holidays and semester edges', () {
    test('a holiday replaces the day and names itself', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[lesson(id: 'l1')],
        holidays: <Holiday>[
          Holiday(
            id: 'h1',
            name: 'Independence Day',
            startDate: kOddMonday,
            endDate: kOddMonday,
          ),
        ],
      );
      expect(day.state, DayState.holiday);
      expect(day.holidayName, 'Independence Day');
      expect(day.lessons, isEmpty);
    });

    test('a multi-day holiday covers every day in its range, inclusive', () {
      final List<Holiday> holidays = <Holiday>[
        Holiday(
          id: 'h1',
          name: 'Autumn break',
          startDate: DateTime(2026, 10, 26),
          endDate: DateTime(2026, 10, 30),
        ),
      ];
      for (final int dayOfMonth in <int>[26, 28, 30]) {
        expect(
          resolve(date: DateTime(2026, 10, dayOfMonth), holidays: holidays).state,
          DayState.holiday,
          reason: 'October $dayOfMonth',
        );
      }
      expect(
        resolve(date: DateTime(2026, 10, 25), holidays: holidays).state,
        isNot(DayState.holiday),
      );
      expect(
        resolve(date: DateTime(2026, 10, 31), holidays: holidays).state,
        isNot(DayState.holiday),
      );
    });

    test('before the semester starts', () {
      final ResolvedDay day = resolve(
        date: DateTime(2026, 8, 20),
        lessons: <Lesson>[lesson(id: 'l1')],
      );
      expect(day.state, DayState.beforeSemester);
      expect(day.lessons, isEmpty);
    });

    test('after the semester ends', () {
      final ResolvedDay day = resolve(
        date: DateTime(2026, 12, 28),
        lessons: <Lesson>[lesson(id: 'l1')],
      );
      expect(day.state, DayState.afterSemester);
      expect(day.lessons, isEmpty);
    });

    test('the first and last days of the semester are inside it', () {
      expect(
        resolve(date: DateTime(2026, 9, 2), lessons: <Lesson>[
          lesson(id: 'l1', weekday: DateTime.wednesday),
        ]).state,
        DayState.classes,
      );
      expect(
        resolve(date: DateTime(2026, 12, 20)).state,
        isNot(DayState.afterSemester),
      );
    });
  });

  group('empty days', () {
    test('a weekday with nothing on is free', () {
      expect(resolve(date: kOddMonday).state, DayState.free);
    });

    test('a weekend with nothing on is a weekend', () {
      expect(resolve(date: DateTime(2026, 9, 19)).state, DayState.weekend);
      expect(resolve(date: DateTime(2026, 9, 20)).state, DayState.weekend);
    });

    test('a Saturday with lessons is a normal day of classes', () {
      expect(
        resolve(
          date: DateTime(2026, 9, 19),
          lessons: <Lesson>[lesson(id: 'sat', weekday: DateTime.saturday)],
        ).state,
        DayState.classes,
      );
    });
  });

  group('now and next', () {
    test('finds the lesson happening right now, and skips cancelled ones', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[
          lesson(id: 'first'),
          lesson(
            id: 'second',
            subject: 'Data Structures',
            start: const LocalTime(9, 30),
            end: const LocalTime(10, 50),
          ),
          lesson(
            id: 'third',
            subject: 'Operating Systems',
            start: const LocalTime(11, 0),
            end: const LocalTime(12, 20),
          ),
        ],
        changes: <LessonChange>[
          LessonChange(
            id: 'ch1',
            courseId: kCourse.id,
            date: kOddMonday,
            kind: ChangeKind.cancelled,
            lessonId: 'second',
            createdAt: DateTime(2026, 9, 10),
          ),
        ],
      );

      final DateTime duringFirst = DateTime(2026, 9, 14, 8, 30);
      expect(day.currentAt(duringFirst)?.subject, 'Linear Algebra');
      // The next lesson is cancelled, so it must be skipped.
      expect(day.nextAfter(duringFirst)?.subject, 'Operating Systems');

      // A cancelled lesson is never "now", even during its slot.
      expect(day.currentAt(DateTime(2026, 9, 14, 10)), isNull);
    });

    test('progress through a lesson', () {
      final ResolvedDay day = resolve(
        date: kOddMonday,
        lessons: <Lesson>[lesson(id: 'l1')],
      );
      final ResolvedLesson l = day.lessons.single;
      expect(l.progressAt(DateTime(2026, 9, 14, 8)), 0);
      expect(l.progressAt(DateTime(2026, 9, 14, 8, 40)), closeTo(0.5, 0.01));
      expect(l.progressAt(DateTime(2026, 9, 14, 9, 20)), 1);
      // Never runs past the ends.
      expect(l.progressAt(DateTime(2026, 9, 14, 7)), 0);
      expect(l.progressAt(DateTime(2026, 9, 14, 23)), 1);
    });
  });
}
