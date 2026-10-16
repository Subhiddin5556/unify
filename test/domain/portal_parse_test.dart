import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_parse.dart';
import 'package:unify/domain/models.dart';

import '../support/portal_reply.dart';

void main() {
  group('the schedule call', () {
    final PortalSchedule parsed = PortalParse.schedule(
      jsonDecode(kScheduleReply),
    );

    test('reads every entry, in the order the semester happens', () {
      expect(parsed.lessons.length, 4);
      expect(parsed.lessons.first.date, DateTime(2026, 9));
      expect(parsed.lessons.first.start, const LocalTime(8, 30));
      expect(parsed.lessons.last.date, DateTime(2026, 12, 25));
    });

    test('splits the subject code from its name', () {
      final DatedLesson first = parsed.lessons.first;
      expect(first.courseCode, 'SS 201');
      expect(first.subject, 'Culturology');
    });

    test('keeps the room, the teacher and the shared-lesson flag', () {
      final DatedLesson first = parsed.lessons.first;
      expect(first.room, '404 CS 2');
      expect(first.teacher, 'Safarbekov Osim');
      expect(first.isShared, isTrue);
      expect(parsed.lessons[2].isShared, isFalse);
    });

    test('maps the portal lesson kinds onto the app\'s own', () {
      expect(parsed.lessons.first.type, LessonType.lecture);
      expect(parsed.lessons[2].type, LessonType.lab);
    });

    test('reads the register, including the note a teacher left', () {
      expect(parsed.lessons.first.status, AttendanceStatus.present);
      expect(parsed.lessons[1].status, AttendanceStatus.absent);
      expect(parsed.lessons[1].attendance?.note, 'Told the dean');
      // A null status is "not marked", not "absent" — the whole semester is
      // null until a teacher opens the register.
      expect(parsed.lessons[2].status, AttendanceStatus.notMarked);
      expect(parsed.lessons[2].attendance?.note, isNull);
    });

    test('anchors the semester to the date range the portal sent', () {
      expect(parsed.semester?.startDate, DateTime(2026, 9));
      expect(parsed.semester?.endDate, DateTime(2026, 12, 25));
      expect(parsed.semester?.id, '17');
    });

    test('no_data is false when there is a semester to show', () {
      expect(parsed.noData, isFalse);
    });
  });

  group('attendance', () {
    final PortalSchedule parsed = PortalParse.schedule(
      jsonDecode(kScheduleReply),
    );

    CourseAttendance of(String code) => parsed.attendance.firstWhere(
      (CourseAttendance c) => c.courseCode == code,
    );

    test('counts come across as sent', () {
      final CourseAttendance bio = of('BIO 108');
      expect(bio.courseName, 'Fundamentals of Biotechnology');
      expect(bio.present, 17);
      expect(bio.notMarked, 79);
      expect(bio.total, 96);
    });

    test('a rate is over the lessons someone decided about, not the semester', () {
      // The portal's own present_pct for this subject is 18, because it divides
      // by all 96 lessons including the 79 nobody has marked. A student who has
      // attended every lesson that was marked is at 100%.
      final CourseAttendance bio = of('BIO 108');
      expect(bio.percent, 100);
      expect(bio.marked, 17);
      expect(bio.expected, 17);
    });

    test('one absence out of six marked reads as 83%', () {
      final CourseAttendance chem = of('CHEM 201');
      expect(chem.expected, 6);
      expect(chem.attended, 5);
      expect(chem.percent, 83);
    });

    test('nothing marked yet has no rate at all, rather than zero', () {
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

    test('a subject on the timetable but missing from the summary is counted '
        'from its own lessons', () {
      // SS 207 appears once in `entries` and not at all in the summary.
      final CourseAttendance ethics = of('SS 207');
      expect(ethics.courseName, 'Ethics and Aesthetics');
      expect(ethics.total, 1);
      expect(ethics.notMarked, 1);
      expect(ethics.hasAnyRecord, isFalse);
    });

    test('a semester that has barely begun says so', () {
      expect(of('BIO 108').isMostlyUnmarked, isTrue);
      expect(of('SS 201').isMostlyUnmarked, isFalse);
    });
  });

  group('a student with nothing published', () {
    final PortalSchedule parsed = PortalParse.schedule(
      jsonDecode(kEmptyScheduleReply),
    );

    test('is no_data, with no semester and no lessons', () {
      expect(parsed.noData, isTrue);
      expect(parsed.lessons, isEmpty);
      expect(parsed.semester, isNull);
    });
  });

  group('replies that are wrong in the usual ways', () {
    test('a row with no date loses that row and nothing else', () {
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[
          <String, Object?>{'start_time': '08:30', 'course': 'X 101 — Nothing'},
          <String, Object?>{
            'date': '2026-09-01',
            'start_time': '08:30',
            'end_time': '09:20',
            'course': 'SS 201 — Culturology',
          },
        ],
      });
      expect(parsed.lessons.length, 1);
      expect(parsed.lessons.single.subject, 'Culturology');
    });

    test('a missing end time becomes a 50-minute lesson', () {
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[
          <String, Object?>{
            'date': '2026-09-01',
            'start_time': '08:30',
            'course': 'SS 201 — Culturology',
          },
        ],
      });
      expect(parsed.lessons.single.end, const LocalTime(9, 20));
    });

    test('numbers sent as strings still count', () {
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'attendance_summary': <Object?>[
          <String, Object?>{
            'course_name': 'SS 201 — Culturology',
            'present': '21',
            'absent': '1',
            'total': '48',
          },
        ],
      });
      expect(parsed.attendance.single.present, 21);
      expect(parsed.attendance.single.percent, 95);
    });

    test('an HTML error page is no data rather than a crash', () {
      expect(PortalParse.schedule('<html>502</html>').noData, isTrue);
      expect(PortalParse.schedule(null).noData, isTrue);
    });
  });

  group('lesson kinds', () {
    test('the portal\'s codes, in both alphabets', () {
      expect(PortalParse.lessonType('theory', 'Th'), LessonType.lecture);
      expect(PortalParse.lessonType('laboratory', 'Lab'), LessonType.lab);
      expect(PortalParse.lessonType('practice', 'Pr'), LessonType.practice);
      expect(PortalParse.lessonType('seminar', 'Sem'), LessonType.seminar);
      expect(PortalParse.lessonType('лекция', null), LessonType.lecture);
      expect(PortalParse.lessonType('практика', null), LessonType.practice);
    });

    test('an exam is a kind of its own, so December is readable', () {
      expect(PortalParse.lessonType('exam', 'Ex'), LessonType.exam);
      expect(PortalParse.lessonType('final_exam', null), LessonType.exam);
      expect(PortalParse.lessonType('midterm', null), LessonType.exam);
      expect(PortalParse.lessonType('экзамен', null), LessonType.exam);
    });

    test('a kind nobody has seen before is not an error', () {
      expect(PortalParse.lessonType('workshop', 'Wk'), LessonType.other);
      expect(PortalParse.lessonType(null, null), LessonType.other);
    });
  });

  group('the sign-in reply', () {
    test('finds the token whatever it is called', () {
      expect(PortalParse.token(<String, Object?>{'token': 'abc'}), 'abc');
      expect(PortalParse.token(<String, Object?>{'access': 'abc'}), 'abc');
      expect(PortalParse.token(<String, Object?>{'access_token': 'abc'}), 'abc');
      expect(
        PortalParse.token(<String, Object?>{
          'data': <String, Object?>{'token': 'abc'},
        }),
        'abc',
      );
      expect(PortalParse.token(<String, Object?>{'ok': true}), isNull);
    });

    test('reads the student, and falls back to what they typed', () {
      final StudentProfile named = PortalParse.profile(<String, Object?>{
        'full_name': 'Azam Barotov',
        'group': 'CS-2A',
        'faculty': 'Computer Science',
      }, username: '210145');
      expect(named.displayName, 'Azam Barotov');
      expect(named.group, 'CS-2A');
      expect(named.programme, 'Computer Science');
      expect(named.affiliation, 'CS-2A');

      final StudentProfile bare = PortalParse.profile(
        <String, Object?>{'token': 'abc'},
        username: '210145',
      );
      expect(bare.displayName, '210145');
      expect(bare.affiliation, isNull);
    });

    test('reads a student nested under the shape an API usually wraps it in', () {
      final StudentProfile nested = PortalParse.profile(<String, Object?>{
        'token': 'abc',
        'student': <String, Object?>{'full_name': 'Azam Barotov', 'group': 'CS-2A'},
      }, username: '210145');
      expect(nested.name, 'Azam Barotov');
      expect(nested.group, 'CS-2A');
    });
  });
}
