import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/schedule_diff.dart';

final DateTime kToday = DateTime(2026, 10, 5);
final DateTime kTomorrow = DateTime(2026, 10, 6);
final DateTime kYesterday = DateTime(2026, 10, 4);

/// The code follows the subject, as it does in the portal: two subjects never
/// share one, and the slot key is built from it.
const Map<String, String> kCodes = <String, String>{
  'Data Structures': 'CS 201',
  'Genetics': 'BIO 203',
};

DatedLesson lesson({
  DateTime? date,
  String subject = 'Data Structures',
  String? code,
  LocalTime start = const LocalTime(9, 30),
  LocalTime end = const LocalTime(10, 50),
  String? room = '204',
  String? teacher = 'Prof. Adrian Holt',
}) => DatedLesson(
  date: date ?? kTomorrow,
  start: start,
  end: end,
  subject: subject,
  courseCode: code ?? kCodes[subject],
  room: room,
  teacher: teacher,
);

({List<DatedLesson> lessons, List<ScheduleChange> changes}) diff({
  List<DatedLesson> previous = const <DatedLesson>[],
  List<DatedLesson> fresh = const <DatedLesson>[],
}) => scheduleDiff(previous: previous, fresh: fresh, from: kToday);

void main() {
  test('the first sync announces nothing', () {
    // Everything is new because the app has never seen any of it, which is not
    // news — it is the timetable arriving.
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          fresh: <DatedLesson>[
            lesson(),
            lesson(subject: 'Genetics'),
          ],
        );
    expect(result.changes, isEmpty);
    expect(result.lessons, hasLength(2));
    expect(result.lessons.every((DatedLesson l) => !l.isNew), isTrue);
  });

  test('a lesson that is gone is kept, struck through, and reported', () {
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[
            lesson(),
            lesson(subject: 'Genetics'),
          ],
          fresh: <DatedLesson>[lesson(subject: 'Genetics')],
        );
    expect(result.lessons, hasLength(2));
    final DatedLesson dropped = result.lessons.firstWhere(
      (DatedLesson l) => l.subject == 'Data Structures',
    );
    expect(dropped.isCancelled, isTrue);
    expect(result.changes, hasLength(1));
    expect(result.changes.single.kind, ScheduleChangeKind.removed);
  });

  test('a lesson that appears is marked new and reported', () {
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[lesson()],
          fresh: <DatedLesson>[
            lesson(),
            lesson(subject: 'Genetics'),
          ],
        );
    expect(result.changes, hasLength(1));
    expect(result.changes.single.kind, ScheduleChangeKind.added);
    expect(result.changes.single.lesson.subject, 'Genetics');
  });

  test('a room change is one change, not two', () {
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[lesson()],
          fresh: <DatedLesson>[lesson(room: '311')],
        );
    expect(result.changes, hasLength(1));
    expect(result.changes.single.kind, ScheduleChangeKind.moved);
    expect(result.lessons.single.previousRoom, '204');
    expect(result.lessons.single.room, '311');
  });

  test('a time change is a move, not a cancellation and an addition', () {
    // The slot key has the time in it, so the same lesson at a new hour arrives
    // as one gone and one appeared. Pairing them back up is what turns
    // "Chemistry cancelled, Chemistry added" into "Chemistry moved to 10:20".
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[lesson()],
          fresh: <DatedLesson>[
            lesson(start: const LocalTime(11, 0), end: const LocalTime(12, 20)),
          ],
        );
    expect(result.changes, hasLength(1));
    expect(result.changes.single.kind, ScheduleChangeKind.moved);
    expect(result.lessons, hasLength(1));
    expect(result.lessons.single.previousStart, const LocalTime(9, 30));
    expect(result.lessons.single.isCancelled, isFalse);
  });

  test('a teacher change is carried but not announced', () {
    // A student needs the room and the time. Being told the lecturer changed is
    // a notification nobody acts on.
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[lesson()],
          fresh: <DatedLesson>[lesson(teacher: 'Marcus Reed')],
        );
    expect(result.changes, isEmpty);
    expect(result.lessons.single.teacher, 'Marcus Reed');
  });

  test('nothing in the past is reported, or carried forward', () {
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(previous: <DatedLesson>[lesson(date: kYesterday)]);
    expect(result.changes, isEmpty);
    expect(result.lessons, isEmpty);
  });

  test('a change already known is not reported twice', () {
    // The second sync sees the ghost it left behind and must not announce it
    // again, which is what would happen on every launch for the rest of the
    // week.
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) first =
        diff(previous: <DatedLesson>[lesson()]);
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) second =
        diff(previous: first.lessons);
    expect(second.changes, isEmpty);
    // And it is still on screen, still struck through.
    expect(second.lessons, hasLength(1));
    expect(second.lessons.single.isCancelled, isTrue);
  });

  test('a lesson that comes back stops being cancelled', () {
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) gone =
        diff(previous: <DatedLesson>[lesson()]);
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) back =
        diff(previous: gone.lessons, fresh: <DatedLesson>[lesson()]);
    expect(back.lessons, hasLength(1));
    expect(back.lessons.single.isCancelled, isFalse);
  });

  test('changes come back in the order the days happen', () {
    final DateTime later = DateTime(2026, 10, 9);
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[
            lesson(date: later, subject: 'Genetics'),
            lesson(),
          ],
        );
    expect(result.changes.first.date, kTomorrow);
    expect(result.changes.last.date, later);
  });
}
