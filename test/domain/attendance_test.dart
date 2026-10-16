import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';

void main() {
  group('reading a status off the wire', () {
    test('the portal\'s own words', () {
      expect(AttendanceStatus.parse('present'), AttendanceStatus.present);
      expect(AttendanceStatus.parse('absent'), AttendanceStatus.absent);
      expect(AttendanceStatus.parse('late'), AttendanceStatus.late);
      expect(AttendanceStatus.parse('excused'), AttendanceStatus.excused);
    });

    test('null is not marked, and not absent', () {
      // Most of a semester is null at any moment, because the lesson has not
      // happened yet. Treating that as an absence is how an honest student is
      // told they are at 18%.
      expect(AttendanceStatus.parse(null), AttendanceStatus.notMarked);
      expect(AttendanceStatus.parse(''), AttendanceStatus.notMarked);
      expect(AttendanceStatus.parse('  '), AttendanceStatus.notMarked);
    });

    test('a sixth state nobody has seen is not an error', () {
      expect(AttendanceStatus.parse('sick'), AttendanceStatus.notMarked);
      expect(AttendanceStatus.parse(7), AttendanceStatus.notMarked);
    });

    test('what each state means', () {
      expect(AttendanceStatus.present.wasThere, isTrue);
      // Late is still being there.
      expect(AttendanceStatus.late.wasThere, isTrue);
      expect(AttendanceStatus.absent.wasThere, isFalse);
      expect(AttendanceStatus.absent.wasMissed, isTrue);
      expect(AttendanceStatus.excused.wasMissed, isFalse);
      expect(AttendanceStatus.notMarked.isMarked, isFalse);
    });
  });

  group('counting a semester', () {
    const CourseAttendance perfect = CourseAttendance(
      courseCode: 'BIO 108',
      courseName: 'Fundamentals of Biotechnology',
      present: 17,
      notMarked: 79,
      total: 96,
    );

    test('a rate counts only the lessons someone decided about', () {
      expect(perfect.marked, 17);
      expect(perfect.expected, 17);
      expect(perfect.percent, 100);
    });

    test('an excused absence is waived, not counted either way', () {
      const CourseAttendance excused = CourseAttendance(
        courseCode: 'SS 201',
        courseName: 'Culturology',
        present: 9,
        absent: 1,
        excused: 2,
        total: 12,
      );
      expect(excused.expected, 10);
      expect(excused.attended, 9);
      expect(excused.percent, 90);
      expect(excused.marked, 12);
    });

    test('late counts as attended', () {
      const CourseAttendance late = CourseAttendance(
        courseCode: 'CS 201',
        courseName: 'Data Structures',
        present: 8,
        late: 2,
        total: 10,
      );
      expect(late.percent, 100);
    });

    test('nothing marked has no rate at all', () {
      const CourseAttendance fresh = CourseAttendance(
        courseCode: 'BIO 201',
        courseName: 'Cell Biology',
        notMarked: 48,
        total: 48,
      );
      expect(fresh.rate, isNull);
      expect(fresh.percent, isNull);
      expect(fresh.hasAnyRecord, isFalse);
    });

    test('a barely-marked semester says so', () {
      expect(perfect.isMostlyUnmarked, isTrue);
      const CourseAttendance later = CourseAttendance(
        courseCode: 'SS 201',
        courseName: 'Culturology',
        present: 21,
        notMarked: 27,
        total: 48,
      );
      expect(later.isMostlyUnmarked, isFalse);
    });

    test('the label is the code and the name together', () {
      expect(perfect.label, 'BIO 108 Fundamentals of Biotechnology');
      const CourseAttendance unnumbered = CourseAttendance(
        courseCode: null,
        courseName: 'Physical Education',
      );
      expect(unnumbered.label, 'Physical Education');
    });
  });

  group('summarising lessons', () {
    DatedLesson lesson(String day, AttendanceStatus status) => DatedLesson(
      date: DateTime.parse('2026-09-$day'),
      start: const LocalTime(8, 0),
      end: const LocalTime(9, 20),
      subject: 'Genetics',
      courseCode: 'BIO 203',
      attendance: AttendanceMark(status: status),
    );

    test('counts a subject from its own lessons', () {
      final List<CourseAttendance> summary = summariseAttendance(
        <DatedLesson>[
          lesson('01', AttendanceStatus.present),
          lesson('02', AttendanceStatus.present),
          lesson('03', AttendanceStatus.absent),
          lesson('04', AttendanceStatus.notMarked),
        ],
      );
      expect(summary, hasLength(1));
      expect(summary.single.present, 2);
      expect(summary.single.absent, 1);
      expect(summary.single.notMarked, 1);
      expect(summary.single.total, 4);
      expect(summary.single.percent, 67);
    });

    test('a dropped lesson is not held against anyone', () {
      final List<CourseAttendance> summary = summariseAttendance(
        <DatedLesson>[
          lesson('01', AttendanceStatus.present),
          DatedLesson(
            date: DateTime(2026, 9, 2),
            start: const LocalTime(8, 0),
            end: const LocalTime(9, 20),
            subject: 'Genetics',
            courseCode: 'BIO 203',
            isCancelled: true,
          ),
        ],
      );
      expect(summary.single.total, 1);
    });
  });
}
