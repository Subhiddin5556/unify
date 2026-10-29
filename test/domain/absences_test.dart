import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';

/// Which lessons the absence figure is made of.
///
/// The number on Profile is the one a student is judged on, so the list behind
/// it has to be exactly the lessons that number counts — no cancelled classes,
/// no late arrivals, nothing the register has not decided about — and newest
/// first, because the one being checked is nearly always the one that just
/// happened.
void main() {
  DatedLesson lesson({
    required String day,
    String subject = 'Culturology',
    String? code = 'SS 201',
    String? teacher = 'Safarbekov Osim',
    AttendanceStatus status = AttendanceStatus.absent,
    bool cancelled = false,
    LocalTime start = const LocalTime(8, 30),
  }) => DatedLesson(
    date: DateTime.parse('2026-09-$day'),
    start: start,
    end: start.plusMinutes(50),
    subject: subject,
    courseCode: code,
    teacher: teacher,
    isCancelled: cancelled,
    attendance: AttendanceMark(status: status),
  );

  test('newest first, whatever order they arrive in', () {
    final List<DatedLesson> missed = absencesInOrder(<DatedLesson>[
      lesson(day: '16'),
      lesson(day: '02'),
      lesson(day: '09'),
    ]);

    expect(
      missed.map((DatedLesson l) => l.date.day),
      <int>[16, 9, 2],
      reason:
          'the absence a student is checking is nearly always the one that '
          'just happened, and oldest-first put it at the bottom of a list '
          'that grows all semester',
    );
  });

  test('one day keeps its own lessons in the order they were taught', () {
    final List<DatedLesson> missed = absencesInOrder(<DatedLesson>[
      lesson(day: '09', start: const LocalTime(14, 0)),
      lesson(day: '16'),
      lesson(day: '09'),
    ]);

    expect(
      missed.map((DatedLesson l) => '${l.date.day} ${l.start.format()}'),
      <String>['16 08:30', '9 08:30', '9 14:00'],
      reason:
          'days descend, but reading one Tuesday backwards helps nobody '
          'remember it',
    );
  });

  test('subjects are not gathered up — the dates stay in one sequence', () {
    final List<DatedLesson> missed = absencesInOrder(<DatedLesson>[
      lesson(day: '01', subject: 'Genetics', code: 'BIO 203'),
      lesson(day: '02'),
      lesson(day: '03', subject: 'Genetics', code: 'BIO 203'),
    ]);

    expect(missed.map((DatedLesson l) => l.courseCode), <String>[
      'BIO 203',
      'SS 201',
      'BIO 203',
    ], reason: 'grouping by subject would shuffle the days out of order');
  });

  test('two on one day are in the order they happened', () {
    final List<DatedLesson> missed = absencesInOrder(<DatedLesson>[
      lesson(day: '01', start: const LocalTime(14, 0)),
      lesson(day: '01', start: const LocalTime(9, 25)),
    ]);

    expect(missed.map((DatedLesson l) => l.start.format()), <String>[
      '09:25',
      '14:00',
    ]);
  });

  test('only absences count', () {
    final List<DatedLesson> missed = absencesInOrder(<DatedLesson>[
      lesson(day: '01', status: AttendanceStatus.present),
      // In the room, so not a miss — the registry keeps late in its own column.
      lesson(day: '02', status: AttendanceStatus.late),
      // Waived.
      lesson(day: '03', status: AttendanceStatus.excused),
      // Nobody has opened the register on it yet.
      lesson(day: '04', status: AttendanceStatus.notMarked),
      lesson(day: '05'),
    ]);

    expect(missed, hasLength(1));
    expect(missed.single.date.day, 5);
  });

  test('a class that did not happen is not one anybody missed', () {
    final List<DatedLesson> missed = absencesInOrder(<DatedLesson>[
      lesson(day: '01', cancelled: true),
      lesson(day: '02'),
    ]);

    expect(missed, hasLength(1));
    expect(missed.single.date.day, 2);
  });

  test('nothing missed is an empty list, not a zero', () {
    expect(absencesInOrder(const <DatedLesson>[]), isEmpty);
  });
}
