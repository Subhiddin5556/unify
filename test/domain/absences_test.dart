import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';

/// Which lessons the absence figure is made of.
///
/// The number on Profile is the one a student can be barred over, so the list
/// behind it has to be exactly the lessons that number counts — no cancelled
/// classes, no late arrivals, nothing the register has not decided about.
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

  test('one subject, every lesson missed in it, soonest first', () {
    final List<SubjectAbsences> subjects = absencesBySubject(<DatedLesson>[
      lesson(day: '09'),
      lesson(day: '02'),
      lesson(day: '16'),
    ]);

    expect(subjects, hasLength(1));
    expect(subjects.single.label, 'SS 201 Culturology');
    expect(subjects.single.count, 3);
    expect(
      subjects.single.lessons.map((DatedLesson l) => l.date.day),
      <int>[2, 9, 16],
    );
    expect(subjects.single.teacher, 'Safarbekov Osim');
  });

  test('the subject missed most is first', () {
    final List<SubjectAbsences> subjects = absencesBySubject(<DatedLesson>[
      lesson(day: '01'),
      lesson(day: '02', subject: 'Genetics', code: 'BIO 203'),
      lesson(day: '03', subject: 'Genetics', code: 'BIO 203'),
      lesson(day: '04', subject: 'Genetics', code: 'BIO 203'),
    ]);

    expect(
      subjects.map((SubjectAbsences s) => s.courseCode),
      <String>['BIO 203', 'SS 201'],
    );
    expect(countedAbsences(subjects), 4);
  });

  test('only absences count', () {
    final List<SubjectAbsences> subjects = absencesBySubject(<DatedLesson>[
      lesson(day: '01', status: AttendanceStatus.present),
      // In the room, so not a miss — the registry keeps late in its own column.
      lesson(day: '02', status: AttendanceStatus.late),
      // Waived.
      lesson(day: '03', status: AttendanceStatus.excused),
      // Nobody has opened the register on it yet.
      lesson(day: '04', status: AttendanceStatus.notMarked),
      lesson(day: '05'),
    ]);

    expect(countedAbsences(subjects), 1);
    expect(subjects.single.lessons.single.date.day, 5);
  });

  test('a class that did not happen is not one anybody missed', () {
    final List<SubjectAbsences> subjects = absencesBySubject(<DatedLesson>[
      lesson(day: '01', cancelled: true),
      lesson(day: '02'),
    ]);

    expect(countedAbsences(subjects), 1);
  });

  test('the teacher is whoever took most of them', () {
    // A subject can be covered once by somebody else, and the name on the
    // group heading should still be the person who teaches it.
    final List<SubjectAbsences> subjects = absencesBySubject(<DatedLesson>[
      lesson(day: '01'),
      lesson(day: '02'),
      lesson(day: '03', teacher: 'A stand-in'),
    ]);

    expect(subjects.single.teacher, 'Safarbekov Osim');
  });

  test('a subject with no code is still a subject', () {
    final List<SubjectAbsences> subjects = absencesBySubject(<DatedLesson>[
      lesson(day: '01', subject: 'Physical Education', code: null),
    ]);

    expect(subjects.single.label, 'Physical Education');
    expect(subjects.single.courseCode, isNull);
  });

  test('nothing missed is an empty list, not a zero', () {
    expect(absencesBySubject(const <DatedLesson>[]), isEmpty);
    expect(countedAbsences(const <SubjectAbsences>[]), 0);
  });
}
