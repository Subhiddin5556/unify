import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/search.dart';
import 'package:unify/domain/timetable_data.dart';

/// Finding a class by subject, teacher or room.
///
/// Today and Week answer "what is now" and "what is this week"; neither
/// answered "when is my next Sociology" or "which room is Pirakova in". The
/// search runs over [resolveDay], so these tests are as much about it agreeing
/// with the day screens — parity, subgroups, holidays, cancellations — as about
/// matching text.
final Course _course = Course(
  id: 'c1',
  shortName: 'CS',
  title: 'Computer science',
  hasSubgroups: true,
  updatedAt: DateTime(2026, 9),
);

/// Monday 5 October 2026 is week 6 of a semester starting Monday 31 August,
/// so it is an even week.
final Semester _semester = Semester(
  id: 's1',
  name: 'Autumn',
  startDate: DateTime(2026, 8, 31),
  endDate: DateTime(2026, 12, 20),
);

Lesson _lesson({
  required String id,
  required int weekday,
  required String subject,
  LocalTime start = const LocalTime(9, 30),
  LocalTime end = const LocalTime(10, 20),
  String? room,
  String? teacher,
  WeekParity week = WeekParity.all,
  int subgroup = Subgroup.all,
}) => Lesson(
  id: id,
  courseId: 'c1',
  weekday: weekday,
  start: start,
  end: end,
  subject: subject,
  room: room,
  teacher: teacher,
  week: week,
  subgroup: subgroup,
);

TimetableData _data({
  List<Lesson>? lessons,
  List<LessonChange> changes = const <LessonChange>[],
  List<Holiday> holidays = const <Holiday>[],
}) => TimetableData(
  semester: _semester,
  holidays: holidays,
  lessons:
      lessons ??
      <Lesson>[
        _lesson(
          id: 'soc',
          weekday: DateTime.thursday,
          subject: 'Sociology',
          room: '407 SOCIAL',
          teacher: 'Shajiei Shadi',
        ),
        _lesson(
          id: 'rus',
          weekday: DateTime.friday,
          subject: 'Russian language by specialty',
          room: '407 SOCIAL',
          teacher: 'Pirakova Muharram',
        ),
      ],
  changes: changes,
);

List<SearchHit> _search(
  String query, {
  TimetableData? data,
  DateTime? from,
  int subgroup = 1,
}) => searchTimetable(
  course: _course,
  subgroup: subgroup,
  data: data ?? _data(),
  query: query,
  from: from ?? DateTime(2026, 10, 5, 10),
);

void main() {
  test('a subject is found, on the next date it happens', () {
    final List<SearchHit> hits = _search('sociology');

    expect(hits, hasLength(1));
    expect(hits.single.lesson.subject, 'Sociology');
    // The Thursday of the week the search starts in.
    expect(hits.single.date, DateTime(2026, 10, 8));
  });

  test('a partial teacher name is enough', () {
    // Nobody types a full name into a search field.
    expect(_search('pira').single.lesson.subject, contains('Russian'));
  });

  test('a room number is enough, and finds everything in it', () {
    expect(_search('407').map((SearchHit h) => h.lesson.subject), hasLength(2));
  });

  test('every term has to match, so two terms narrow rather than widen', () {
    expect(_search('407 sociology'), hasLength(1));
    expect(_search('407 chemistry'), isEmpty);
  });

  test('case and spacing do not matter', () {
    expect(_search('  SOCIOLOGY  '), hasLength(1));
  });

  test('an empty query finds nothing rather than everything', () {
    expect(_search(''), isEmpty);
    expect(_search('   '), isEmpty);
  });

  test('a weekly class is listed once, not once per remaining week', () {
    // Four weeks of lookahead would otherwise return four identical Thursdays.
    final List<SearchHit> hits = _search('sociology');
    expect(hits, hasLength(1));
    expect(hits.single.date, DateTime(2026, 10, 8));
  });

  test('results are soonest first', () {
    final List<DateTime> dates = _search(
      '407',
    ).map((SearchHit h) => h.date).toList();
    expect(dates, <DateTime>[DateTime(2026, 10, 8), DateTime(2026, 10, 9)]);
  });

  test('a class that finished earlier today is not the next one', () {
    final TimetableData data = _data(
      lessons: <Lesson>[
        _lesson(
          id: 'soc',
          weekday: DateTime.monday,
          subject: 'Sociology',
          start: const LocalTime(8, 0),
          end: const LocalTime(9, 20),
        ),
      ],
    );

    // 10:00 on the Monday: the 08:00 lesson is over, so the answer is the
    // Monday after, not this morning.
    expect(
      _search('sociology', data: data, from: DateTime(2026, 10, 5, 10)).single.date,
      DateTime(2026, 10, 12),
    );
    // At 08:30 it is still running, so it is still the answer.
    expect(
      _search('sociology', data: data, from: DateTime(2026, 10, 5, 8, 30)).single.date,
      DateTime(2026, 10, 5),
    );
  });

  test('parity is respected, because the one resolver applies it', () {
    final TimetableData data = _data(
      lessons: <Lesson>[
        _lesson(
          id: 'lab',
          weekday: DateTime.tuesday,
          subject: 'Physics lab',
          week: WeekParity.odd,
        ),
      ],
    );

    // The Monday of the search is in an even week, so the next odd Tuesday is
    // the following one.
    expect(
      _search('physics', data: data).single.date,
      DateTime(2026, 10, 13),
    );
  });

  test('another subgroup\'s lesson is not findable', () {
    final TimetableData data = _data(
      lessons: <Lesson>[
        _lesson(
          id: 'lab2',
          weekday: DateTime.tuesday,
          subject: 'Chemistry lab',
          subgroup: 2,
        ),
      ],
    );

    expect(_search('chemistry', data: data, subgroup: 2), hasLength(1));
    expect(_search('chemistry', data: data), isEmpty);
  });

  test('a holiday is skipped, so the date offered is one with classes', () {
    final TimetableData data = _data(
      holidays: <Holiday>[
        Holiday(
          id: 'h',
          name: 'Reading day',
          startDate: DateTime(2026, 10, 8),
          endDate: DateTime(2026, 10, 8),
        ),
      ],
    );

    expect(_search('sociology', data: data).single.date, DateTime(2026, 10, 15));
  });

  test('a cancelled class is still found, and says it is cancelled', () {
    final TimetableData data = _data(
      changes: <LessonChange>[
        LessonChange(
          id: 'ch',
          courseId: 'c1',
          lessonId: 'soc',
          date: DateTime(2026, 10, 8),
          kind: ChangeKind.cancelled,
          createdAt: DateTime(2026, 10),
        ),
      ],
    );

    // Hiding it would be worse: "my next Sociology" is the Thursday after, but
    // a student who looks for Thursday's needs to be told it is off.
    final SearchHit hit = _search('sociology', data: data).single;
    expect(hit.date, DateTime(2026, 10, 8));
    expect(hit.lesson.isCancelled, isTrue);
  });

  test('a moved room is searchable by its new number, not its old one', () {
    final TimetableData data = _data(
      changes: <LessonChange>[
        LessonChange(
          id: 'ch',
          courseId: 'c1',
          lessonId: 'soc',
          date: DateTime(2026, 10, 8),
          kind: ChangeKind.modified,
          newRoom: '311 ANNEX',
          createdAt: DateTime(2026, 10),
        ),
      ],
    );

    expect(_search('311', data: data).single.lesson.room, '311 ANNEX');
  });
}
