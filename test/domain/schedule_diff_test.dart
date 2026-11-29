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
  AttendanceStatus? status,
}) => DatedLesson(
  date: date ?? kTomorrow,
  start: start,
  end: end,
  subject: subject,
  courseCode: code ?? kCodes[subject],
  room: room,
  teacher: teacher,
  attendance: status == null ? null : AttendanceMark(status: status),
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

  test('nothing in the past is reported', () {
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(previous: <DatedLesson>[lesson(date: kYesterday)]);
    expect(result.changes, isEmpty);
  });

  group('a day that has already happened', () {
    test('keeps the timetable the app recorded, even with nothing to sync '
        'against', () {
      // The portal sends the whole semester every time, so in practice there
      // is always a row to compare against. When there is not — the registry
      // trimmed the term, a reply arrived short — the day a student lived
      // through is still the day they lived through, and the absence recorded
      // against it is still theirs.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          diff(previous: <DatedLesson>[lesson(date: kYesterday)]);
      expect(result.lessons, hasLength(1));
      expect(result.lessons.single.date, kYesterday);
      expect(result.lessons.single.room, '204');
      expect(result.lessons.single.isCancelled, isFalse);
    });

    test('is not rewritten by a reply that now says otherwise', () {
      // The change is real, and it is published today: it takes effect from
      // today forward and does not reach back into a Monday nobody can attend
      // again.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          diff(
            previous: <DatedLesson>[lesson(date: kYesterday)],
            fresh: <DatedLesson>[lesson(date: kYesterday, room: '311')],
          );
      expect(result.lessons.single.room, '204');
      expect(result.changes, isEmpty);
    });

    test('still takes the register, which is the point of the exception', () {
      // A teacher marks the register that evening, or on Friday for the whole
      // week. Freezing that too would mean a student's absences stopped
      // arriving the moment the lesson ended.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          diff(
            previous: <DatedLesson>[lesson(date: kYesterday)],
            fresh: <DatedLesson>[
              lesson(
                date: kYesterday,
                room: '311',
                status: AttendanceStatus.absent,
              ),
            ],
          );
      expect(result.lessons.single.status, AttendanceStatus.absent);
      // And nothing else off that row.
      expect(result.lessons.single.room, '204');
    });

    test('takes a lesson back-filled onto it, and says nothing', () {
      // A makeup class entered late, or a register opened against something
      // this phone never saw. An absence the app hides is one a student is
      // never warned about — but a change to last Monday is not news either.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          diff(
            previous: <DatedLesson>[lesson()],
            fresh: <DatedLesson>[
              lesson(),
              lesson(date: kYesterday, subject: 'Genetics'),
            ],
          );
      expect(result.lessons, hasLength(2));
      expect(result.lessons.first.date, kYesterday);
      expect(result.lessons.first.isNew, isFalse);
      expect(result.changes, isEmpty);
    });

    test('stops carrying the news it was carrying', () {
      // "Added" and "204 → 311" are news. Once the day is over there is
      // nothing to act on, and a class somebody sat is simply a class they
      // sat.
      final DatedLesson wasNews = lesson(date: kYesterday)
          .copyWith(isNew: true, previousRoom: '101');
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          diff(
            previous: <DatedLesson>[wasNews],
            fresh: <DatedLesson>[lesson(date: kYesterday)],
          );
      expect(result.lessons.single.isNew, isFalse);
      expect(result.lessons.single.hasChanged, isFalse);
    });

    test('is let go once the portal has moved on to the next term', () {
      // Frozen is not the same as kept forever. Without a line under the
      // record a phone would carry every semester it had ever synced, and
      // last year's absences would turn up on this year's list.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          scheduleDiff(
            previous: <DatedLesson>[
              lesson(date: DateTime(2026, 5, 12)),
              lesson(date: kYesterday),
            ],
            fresh: const <DatedLesson>[],
            from: kToday,
            recordedFrom: DateTime(2026, 9),
          );
      expect(result.lessons, hasLength(1));
      expect(result.lessons.single.date, kYesterday);
    });

    test('is kept while the portal has published no semester to run with', () {
      // A reply that says nothing is not grounds for throwing away a
      // student's own history.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          scheduleDiff(
            previous: <DatedLesson>[lesson(date: DateTime(2026, 5, 12))],
            fresh: const <DatedLesson>[],
            from: kToday,
          );
      expect(result.lessons, hasLength(1));
    });

    test('drops a class that was dropped before its day came', () {
      // It never happened, and the strike-through has said all it had to say.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
          diff(
            previous: <DatedLesson>[
              lesson(date: kYesterday).copyWith(isCancelled: true),
            ],
          );
      expect(result.lessons, isEmpty);
    });
  });

  group('a change that has been announced', () {
    test('still reads as a move on the next sync', () {
      // The app syncs every time it is opened. Comparing a fresh timetable
      // against a stored copy that already agrees with it finds nothing — so
      // without carrying the annotation, the "204 → 311" announced at 09:00
      // was gone from the day by 09:05, while the card on Today still said a
      // class had moved.
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) first =
          diff(
            previous: <DatedLesson>[lesson()],
            fresh: <DatedLesson>[lesson(room: '311')],
          );
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) second =
          diff(
            previous: first.lessons,
            fresh: <DatedLesson>[lesson(room: '311')],
          );
      expect(second.changes, isEmpty, reason: 'and is not announced twice');
      expect(second.lessons.single.previousRoom, '204');
      expect(second.lessons.single.room, '311');
    });

    test('still reads as an addition on the next sync', () {
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) first =
          diff(
            previous: <DatedLesson>[lesson()],
            fresh: <DatedLesson>[
              lesson(),
              lesson(subject: 'Genetics'),
            ],
          );
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) second =
          diff(
            previous: first.lessons,
            fresh: <DatedLesson>[
              lesson(),
              lesson(subject: 'Genetics'),
            ],
          );
      expect(second.changes, isEmpty);
      expect(
        second.lessons
            .firstWhere((DatedLesson l) => l.subject == 'Genetics')
            .isNew,
        isTrue,
      );
    });

    test('is re-annotated against where it was this time, not last time', () {
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) first =
          diff(
            previous: <DatedLesson>[lesson()],
            fresh: <DatedLesson>[lesson(room: '311')],
          );
      final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) again =
          diff(
            previous: first.lessons,
            fresh: <DatedLesson>[lesson(room: '412')],
          );
      expect(again.changes, hasLength(1));
      expect(again.lessons.single.previousRoom, '311');
    });
  });

  test('every change carries the day it was published', () {
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[lesson()],
          fresh: <DatedLesson>[lesson(subject: 'Genetics')],
        );
    expect(result.changes, hasLength(2));
    expect(
      result.changes.every((ScheduleChange c) => c.publishedOn == kToday),
      isTrue,
    );
  });

  test('a new semester arriving is not thirty separate additions', () {
    // Every lesson the app holds is by then in the past, so the days ahead
    // have nothing to compare against. That is a timetable arriving, which is
    // what the first sync of anything is, and not news.
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) result =
        diff(
          previous: <DatedLesson>[lesson(date: kYesterday)],
          fresh: <DatedLesson>[
            lesson(date: kYesterday),
            lesson(),
            lesson(subject: 'Genetics'),
          ],
        );
    expect(result.changes, isEmpty);
    expect(result.lessons, hasLength(3));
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

  group('what the changed list keeps', () {
    ScheduleChange change({DateTime? on, DateTime? about, String? subject}) =>
        ScheduleChange(
          kind: ScheduleChangeKind.moved,
          lesson: lesson(
            date: about ?? kTomorrow,
            subject: subject ?? 'Data Structures',
          ),
          publishedOn: on,
        );

    test('a change published today', () {
      expect(
        changesWorthKeeping(
          previous: const <ScheduleChange>[],
          fresh: <ScheduleChange>[change(on: kToday)],
          at: kToday,
        ),
        hasLength(1),
      );
    });

    test('and drops it a week after it was published', () {
      // The list already drops a change once the day it is about is over,
      // which is the right rule for tomorrow's lesson and the wrong one for
      // the exam in five weeks: a room change published in November would
      // otherwise sit on Today until Christmas.
      final ScheduleChange old = change(
        on: DateTime(2026, 10, 5),
        about: DateTime(2026, 12, 20),
      );
      expect(
        changesWorthKeeping(
          previous: <ScheduleChange>[old],
          fresh: const <ScheduleChange>[],
          at: DateTime(2026, 10, 12),
        ),
        hasLength(1),
        reason: 'a week old is still news',
      );
      expect(
        changesWorthKeeping(
          previous: <ScheduleChange>[old],
          fresh: const <ScheduleChange>[],
          at: DateTime(2026, 10, 13),
        ),
        isEmpty,
      );
    });

    test('a change about a day that has gone, however new', () {
      expect(
        changesWorthKeeping(
          previous: <ScheduleChange>[change(on: kToday, about: kYesterday)],
          fresh: const <ScheduleChange>[],
          at: kToday,
        ),
        isEmpty,
      );
    });

    test('one out of a cache written before changes were stamped', () {
      // Nothing to count a week from. Kept until the day it is about is over,
      // which is the only rule that ever applied to it.
      expect(
        changesWorthKeeping(
          previous: <ScheduleChange>[change(about: DateTime(2026, 12, 20))],
          fresh: const <ScheduleChange>[],
          at: kToday,
        ),
        hasLength(1),
      );
    });

    test('and the day a change it already has was published', () {
      final DateTime monday = DateTime(2026, 10, 5);
      final List<ScheduleChange> kept = changesWorthKeeping(
        previous: <ScheduleChange>[change(on: monday)],
        fresh: <ScheduleChange>[change(on: DateTime(2026, 10, 6))],
        at: DateTime(2026, 10, 6),
      );
      expect(kept, hasLength(1));
      expect(kept.single.publishedOn, monday);
    });

    test('but a slot that moved again carries the newer arrow', () {
      // A room changed 204 -> 311 on Monday and 311 -> 410 on Wednesday. The
      // lesson on the timetable shows the second; the list used to go on
      // showing the first, because it was keyed only by kind and slot and
      // the older one got there first. Two places saying different things
      // about the same class.
      final ScheduleChange monday = ScheduleChange(
        kind: ScheduleChangeKind.moved,
        lesson: lesson(room: '311').copyWith(previousRoom: '204'),
        publishedOn: DateTime(2026, 10, 5),
      );
      final ScheduleChange wednesday = ScheduleChange(
        kind: ScheduleChangeKind.moved,
        lesson: lesson(room: '410').copyWith(previousRoom: '311'),
        publishedOn: DateTime(2026, 10, 7),
      );

      final List<ScheduleChange> kept = changesWorthKeeping(
        previous: <ScheduleChange>[monday],
        fresh: <ScheduleChange>[wednesday],
        at: DateTime(2026, 10, 7),
      );

      expect(kept, hasLength(1));
      expect(kept.single.lesson.room, '410');
      expect(kept.single.lesson.previousRoom, '311');
      expect(kept.single.publishedOn, DateTime(2026, 10, 7));
    });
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
