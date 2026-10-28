import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/dates.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/search.dart';
import 'package:unify/domain/timetable_data.dart';

/// Finding a class by subject, code, teacher or room.
///
/// Today and Week answer "what is now" and "what is this week"; neither
/// answered "when is my next Sociology" or "which room is Pirakova in". The
/// search runs over [resolveDay], so these tests are as much about it agreeing
/// with the day screens — cancellations, moved rooms, semester bounds — as
/// about matching text.
final Semester _semester = Semester(
  id: 's1',
  name: 'Autumn',
  startDate: DateTime(2026, 8, 31),
  endDate: DateTime(2026, 12, 20),
);

/// The portal sends every lesson of the semester on its own date, so a test
/// fixture has to as well: this repeats a weekly slot across the window.
List<DatedLesson> _weekly({
  required int weekday,
  required String subject,
  String? code,
  LocalTime start = const LocalTime(9, 30),
  LocalTime end = const LocalTime(10, 20),
  String? room,
  String? teacher,
  int everyNWeeks = 1,
  Set<String> cancelledOn = const <String>{},
  Map<String, String> roomOn = const <String, String>{},
}) {
  final List<DatedLesson> lessons = <DatedLesson>[];
  DateTime date = Dates.startOfWeek(_semester.startDate);
  int week = 0;
  while (!date.isAfter(_semester.endDate)) {
    final DateTime day = Dates.addDays(date, weekday - 1);
    if (week % everyNWeeks == 0 && !day.isBefore(_semester.startDate)) {
      final String key = Dates.key(day);
      lessons.add(
        DatedLesson(
          date: day,
          start: start,
          end: end,
          subject: subject,
          courseCode: code,
          room: roomOn[key] ?? room,
          teacher: teacher,
          isCancelled: cancelledOn.contains(key),
          previousRoom: roomOn.containsKey(key) ? room : null,
        ),
      );
    }
    date = Dates.addDays(date, 7);
    week++;
  }
  return lessons;
}

TimetableData _data({List<DatedLesson>? lessons}) => TimetableData(
  semester: _semester,
  dated:
      lessons ??
      <DatedLesson>[
        ..._weekly(
          weekday: DateTime.thursday,
          subject: 'Sociology',
          code: 'SS 301',
          room: '407 SOCIAL',
          teacher: 'Shajiei Shadi',
        ),
        ..._weekly(
          weekday: DateTime.friday,
          subject: 'Russian language by specialty',
          code: 'RUS 201',
          room: '407 SOCIAL',
          teacher: 'Pirakova Muharram',
        ),
      ],
);

List<SearchHit> _search(String query, {TimetableData? data, DateTime? from}) =>
    searchTimetable(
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

  test('a subject code is enough', () {
    // A student who knows their timetable as "SS 301" should not have to
    // remember that it is called Sociology.
    expect(_search('ss 301').single.lesson.subject, 'Sociology');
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
    final List<DateTime> dates = _search('407')
        .map((SearchHit h) => h.date)
        .toList();
    expect(dates, <DateTime>[DateTime(2026, 10, 8), DateTime(2026, 10, 9)]);
  });

  test('a class that finished earlier today is not the next one', () {
    final TimetableData data = _data(
      lessons: _weekly(
        weekday: DateTime.monday,
        subject: 'Sociology',
        code: 'SS 301',
        start: const LocalTime(8, 0),
        end: const LocalTime(9, 20),
      ),
    );

    // 10:00 on the Monday: the 08:00 lesson is over, so the answer is the
    // Monday after, not this morning.
    expect(
      _search(
        'sociology',
        data: data,
        from: DateTime(2026, 10, 5, 10),
      ).single.date,
      DateTime(2026, 10, 12),
    );
    // At 08:30 it is still running, so it is still the answer.
    expect(
      _search(
        'sociology',
        data: data,
        from: DateTime(2026, 10, 5, 8, 30),
      ).single.date,
      DateTime(2026, 10, 5),
    );
  });

  test('a fortnightly class is found on the week it actually runs', () {
    final TimetableData data = _data(
      lessons: _weekly(
        weekday: DateTime.tuesday,
        subject: 'Physics lab',
        code: 'PHYS 211',
        everyNWeeks: 2,
      ),
    );
    // Week 1 begins Monday 31 August, so the fortnightly Tuesdays are the
    // 1st, 15th, 29th — the next one after 5 October is the 13th.
    expect(_search('physics', data: data).single.date, DateTime(2026, 10, 13));
  });

  test('a day with no lessons is skipped, so the date offered has classes', () {
    // A university holiday reaches the app as a date the portal simply sent no
    // lessons for.
    final TimetableData data = _data(
      lessons: _weekly(
        weekday: DateTime.thursday,
        subject: 'Sociology',
        code: 'SS 301',
      )..removeWhere((DatedLesson l) => Dates.key(l.date) == '2026-10-08'),
    );
    expect(
      _search('sociology', data: data).single.date,
      DateTime(2026, 10, 15),
    );
  });

  test('a cancelled class is still found, and says it is cancelled', () {
    final TimetableData data = _data(
      lessons: _weekly(
        weekday: DateTime.thursday,
        subject: 'Sociology',
        code: 'SS 301',
        cancelledOn: <String>{'2026-10-08'},
      ),
    );

    // Hiding it would be worse: "my next Sociology" is the Thursday after, but
    // a student who looks for Thursday's needs to be told it is off.
    final SearchHit hit = _search('sociology', data: data).single;
    expect(hit.date, DateTime(2026, 10, 8));
    expect(hit.lesson.isCancelled, isTrue);
  });

  test('a moved room is searchable by its new number, not its old one', () {
    final TimetableData data = _data(
      lessons: _weekly(
        weekday: DateTime.thursday,
        subject: 'Sociology',
        code: 'SS 301',
        room: '407',
        roomOn: <String, String>{'2026-10-08': '311'},
      ),
    );

    expect(_search('311', data: data).single.date, DateTime(2026, 10, 8));
    // The old room still finds the weeks that are still in it.
    expect(_search('407', data: data).single.date, DateTime(2026, 10, 15));
  });

  test('nothing is offered from after the semester ends', () {
    expect(_search('sociology', from: DateTime(2026, 12, 19)), isEmpty);
  });
}
