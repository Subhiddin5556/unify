import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/resolve_day.dart';
import 'package:unify/domain/timetable_data.dart';

// A semester starting Wednesday 2 September 2026. Week 1 is 31 Aug – 6 Sep,
// so Monday 7 September is week 2 and Monday 14 September is week 3.
final Semester kSemester = Semester(
  id: 's1',
  name: 'Autumn 2026',
  startDate: DateTime(2026, 9, 2),
  endDate: DateTime(2026, 12, 20),
);

final DateTime kMonday = DateTime(2026, 9, 14); // week 3
final DateTime kTuesday = DateTime(2026, 9, 15);

DatedLesson lesson({
  DateTime? date,
  String subject = 'Linear Algebra',
  String? code = 'MATH 201',
  LocalTime start = const LocalTime(8, 0),
  LocalTime end = const LocalTime(9, 20),
  String? room = '204',
  String? teacher = 'Dr. Elena Vasquez',
  LessonType type = LessonType.lecture,
  AttendanceStatus status = AttendanceStatus.notMarked,
  bool isCancelled = false,
  bool isNew = false,
  String? previousRoom,
  LocalTime? previousStart,
}) => DatedLesson(
  date: date ?? kMonday,
  start: start,
  end: end,
  subject: subject,
  courseCode: code,
  type: type,
  room: room,
  teacher: teacher,
  attendance: status == AttendanceStatus.notMarked
      ? null
      : AttendanceMark(status: status),
  isCancelled: isCancelled,
  isNew: isNew,
  previousRoom: previousRoom,
  previousStart: previousStart,
);

ResolvedDay resolve({
  required DateTime date,
  List<DatedLesson> lessons = const <DatedLesson>[],
  Semester? semester,
  bool withSemester = true,
}) => resolveDay(
  date: date,
  data: TimetableData(
    semester: withSemester ? (semester ?? kSemester) : null,
    dated: lessons,
  ),
);

void main() {
  group('the lessons of a day', () {
    test('only the lessons on that date show', () {
      final ResolvedDay day = resolve(
        date: kMonday,
        lessons: <DatedLesson>[
          lesson(),
          lesson(date: kTuesday, subject: 'Physics', code: 'PHYS 201'),
        ],
      );
      expect(day.lessons.map((ResolvedLesson l) => l.subject), <String>[
        'Linear Algebra',
      ]);
    });

    test('lessons come back in the order the day happens', () {
      final ResolvedDay day = resolve(
        date: kMonday,
        lessons: <DatedLesson>[
          lesson(
            subject: 'Operating Systems',
            start: const LocalTime(13, 0),
            end: const LocalTime(14, 20),
          ),
          lesson(),
          lesson(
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

    test('the time of day in a date is ignored', () {
      final ResolvedDay day = resolve(
        date: DateTime(2026, 9, 14, 23, 30),
        lessons: <DatedLesson>[lesson()],
      );
      expect(day.lessons, hasLength(1));
      expect(day.date, DateTime(2026, 9, 14));
    });

    test('the code, the room and the teacher come through', () {
      final ResolvedLesson first = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson()],
      ).lessons.single;
      expect(first.courseCode, 'MATH 201');
      expect(first.room, '204');
      expect(first.teacher, 'Dr. Elena Vasquez');
      expect(first.source, isNotNull);
    });
  });

  group('the register', () {
    test('comes through on the resolved lesson', () {
      final ResolvedLesson marked = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson(status: AttendanceStatus.absent)],
      ).lessons.single;
      expect(marked.status, AttendanceStatus.absent);
      expect(marked.isMarked, isTrue);
    });

    test('an unmarked lesson is not an absent one', () {
      final ResolvedLesson unmarked = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson()],
      ).lessons.single;
      expect(unmarked.status, AttendanceStatus.notMarked);
      expect(unmarked.isMarked, isFalse);
    });
  });

  group('what the last sync changed', () {
    test('a dropped lesson is kept, and marked', () {
      final ResolvedDay day = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson(isCancelled: true)],
      );
      // `docs/portal-api.md`: a cancelled lesson stays on the day, struck through. A class
      // that quietly disappears is the one thing a student must not have to
      // notice for themselves.
      expect(day.lessons, hasLength(1));
      expect(day.lessons.single.isCancelled, isTrue);
      expect(day.activeCount, 0);
      expect(day.hasChanges, isTrue);
    });

    test('a cancelled lesson is never "now", however the clock reads', () {
      final ResolvedLesson cancelled = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson(isCancelled: true)],
      ).lessons.single;
      expect(cancelled.isOngoing(DateTime(2026, 9, 14, 8, 30)), isFalse);
    });

    test('the next lesson skips a cancelled one', () {
      final ResolvedDay day = resolve(
        date: kMonday,
        lessons: <DatedLesson>[
          lesson(isCancelled: true),
          lesson(
            subject: 'Data Structures',
            start: const LocalTime(9, 30),
            end: const LocalTime(10, 50),
          ),
        ],
      );
      final ResolvedLesson? next = day.nextAfter(DateTime(2026, 9, 14, 7));
      expect(next?.subject, 'Data Structures');
    });

    test('a moved room remembers where it was', () {
      final ResolvedLesson moved = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson(room: '311', previousRoom: '204')],
      ).lessons.single;
      expect(moved.previousRoom, '204');
      expect(moved.room, '311');
      expect(moved.hasChange, isTrue);
      expect(moved.timeChanged, isFalse);
    });

    test('a moved time remembers when it was', () {
      final ResolvedLesson moved = resolve(
        date: kMonday,
        lessons: <DatedLesson>[
          lesson(
            start: const LocalTime(10, 20),
            end: const LocalTime(11, 40),
            previousStart: const LocalTime(8, 0),
          ),
        ],
      ).lessons.single;
      expect(moved.timeChanged, isTrue);
      expect(moved.previousStart, const LocalTime(8, 0));
    });

    test('a newly added lesson says so', () {
      final ResolvedLesson added = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson(isNew: true)],
      ).lessons.single;
      expect(added.isNew, isTrue);
      expect(added.hasChange, isTrue);
    });
  });

  group('the shape of a day', () {
    test('a weekday with lessons has classes', () {
      expect(
        resolve(date: kMonday, lessons: <DatedLesson>[lesson()]).state,
        DayState.classes,
      );
    });

    test('a weekday with nothing on is free, not an error', () {
      expect(resolve(date: kMonday).state, DayState.free);
    });

    test('Saturday and Sunday with nothing on are the weekend', () {
      expect(resolve(date: DateTime(2026, 9, 19)).state, DayState.weekend);
      expect(resolve(date: DateTime(2026, 9, 20)).state, DayState.weekend);
    });

    test('a Saturday with lessons is a teaching day', () {
      // `docs/development.md`: Saturday is always shown, because it is taught.
      final ResolvedDay saturday = resolve(
        date: DateTime(2026, 9, 19),
        lessons: <DatedLesson>[lesson(date: DateTime(2026, 9, 19))],
      );
      expect(saturday.state, DayState.classes);
    });

    test('before the semester starts, and after it ends', () {
      expect(
        resolve(date: DateTime(2026, 8, 20)).state,
        DayState.beforeSemester,
      );
      expect(
        resolve(date: DateTime(2027, 1, 10)).state,
        DayState.afterSemester,
      );
    });

    test('a lesson outside the semester is not shown', () {
      // The portal can send a date range that a stray lesson falls outside of,
      // and the range is what the app has agreed to show.
      final ResolvedDay day = resolve(
        date: DateTime(2026, 8, 31),
        lessons: <DatedLesson>[lesson(date: DateTime(2026, 8, 31))],
      );
      expect(day.lessons, isEmpty);
      expect(day.state, DayState.beforeSemester);
    });

    test('with no semester at all, every lesson still shows', () {
      // A student the portal has published no date range for still has a
      // timetable, and it is better shown than hidden.
      final ResolvedDay day = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson()],
        withSemester: false,
      );
      expect(day.lessons, hasLength(1));
      expect(day.weekNumber, isNull);
    });
  });

  group('the week number', () {
    test('counts from the Monday of the week the semester starts in', () {
      expect(resolve(date: DateTime(2026, 9, 2)).weekNumber, 1);
      expect(resolve(date: DateTime(2026, 9, 7)).weekNumber, 2);
      expect(resolve(date: kMonday).weekNumber, 3);
    });
  });

  group('now, next and progress', () {
    final DateTime duringFirst = DateTime(2026, 9, 14, 8, 30);

    test('the lesson happening now is the one the clock is inside', () {
      final ResolvedDay day = resolve(
        date: kMonday,
        lessons: <DatedLesson>[
          lesson(),
          lesson(
            subject: 'Data Structures',
            start: const LocalTime(9, 30),
            end: const LocalTime(10, 50),
          ),
        ],
      );
      expect(day.currentAt(duringFirst)?.subject, 'Linear Algebra');
      expect(day.nextAfter(duringFirst)?.subject, 'Data Structures');
    });

    test('progress is 0 at the start and 1 at the end', () {
      final ResolvedLesson first = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson()],
      ).lessons.single;
      expect(first.progressAt(DateTime(2026, 9, 14, 8)), 0);
      expect(first.progressAt(DateTime(2026, 9, 14, 9, 20)), 1);
      expect(
        first.progressAt(DateTime(2026, 9, 14, 8, 42)),
        closeTo(0.525, 0.01),
      );
    });

    test('nothing is current before the day starts or after it ends', () {
      final ResolvedDay day = resolve(
        date: kMonday,
        lessons: <DatedLesson>[lesson()],
      );
      expect(day.currentAt(DateTime(2026, 9, 14, 7)), isNull);
      expect(day.currentAt(DateTime(2026, 9, 14, 20)), isNull);
    });
  });
}
