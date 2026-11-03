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

    test('a late arrival is attendance, and costs nothing', () {
      // Settled by holding the app next to the portal's own web profile: the
      // app said two absences more than the registry did, and the student had
      // two late marks. `attendance_summary` keeps `late` in its own column,
      // apart from `absent`, so folding the two together was the app being
      // stricter than the university.
      const CourseAttendance late = CourseAttendance(
        courseCode: 'CS 201',
        courseName: 'Data Structures',
        present: 8,
        late: 2,
        total: 10,
      );
      expect(late.expected, 10);
      expect(late.attended, 10);
      expect(late.percent, 100);
      expect(late.absences, 0, reason: 'they were in the room');
    });

    test('two late marks are the two absences that should not be there', () {
      // The reported bug, as a number: eleven absences on the portal, thirteen
      // in the app.
      const CourseAttendance semester = CourseAttendance(
        courseCode: null,
        courseName: 'Everything',
        present: 60,
        absent: 11,
        late: 2,
        total: 96,
      );
      expect(semester.absences, 11);
    });

    test('an excused absence is in neither half', () {
      const CourseAttendance excused = CourseAttendance(
        courseCode: 'SS 201',
        courseName: 'Culturology',
        present: 9,
        excused: 3,
        total: 12,
      );
      expect(excused.percent, 100);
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
      final List<CourseAttendance> summary = summariseAttendance(<DatedLesson>[
        lesson('01', AttendanceStatus.present),
        lesson('02', AttendanceStatus.present),
        lesson('03', AttendanceStatus.absent),
        lesson('04', AttendanceStatus.notMarked),
      ]);
      expect(summary, hasLength(1));
      expect(summary.single.present, 2);
      expect(summary.single.absent, 1);
      expect(summary.single.notMarked, 1);
      expect(summary.single.total, 4);
      expect(summary.single.percent, 67);
    });

    test('the same subject, spelled two ways, is the same subject', () {
      CourseAttendance row(String? code, String name) =>
          CourseAttendance(courseCode: code, courseName: name);

      // The code decides it when both sides have one.
      expect(
        sameSubject(row('CS 107', 'Programming'), row('CS-107', 'Programming')),
        isTrue,
      );
      expect(
        sameSubject(row('CS107', 'Programming I'), row('CS 107', 'Prog')),
        isTrue,
      );
      // The name decides it when either side has none.
      expect(
        sameSubject(
          row(null, 'Physical Education'),
          row('PE 101', 'Physical education'),
        ),
        isTrue,
      );
      // And two different subjects stay two subjects.
      expect(
        sameSubject(row('CS 107', 'Programming'), row('CS 108', 'Programming')),
        isFalse,
      );
      expect(
        sameSubject(row(null, 'Genetics'), row(null, 'Culturology')),
        isFalse,
      );
    });

    test('a dropped lesson is not held against anyone', () {
      final List<CourseAttendance> summary = summariseAttendance(<DatedLesson>[
        lesson('01', AttendanceStatus.present),
        DatedLesson(
          date: DateTime(2026, 9, 2),
          start: const LocalTime(8, 0),
          end: const LocalTime(9, 20),
          subject: 'Genetics',
          courseCode: 'BIO 203',
          isCancelled: true,
        ),
      ]);
      expect(summary.single.total, 1);
    });
  });

  group('where the absences are', () {
    CourseAttendance subject(
      String code,
      int absent, {
      int total = 32,
      bool fromPortal = true,
    }) => CourseAttendance(
      courseCode: code,
      courseName: 'Subject $code',
      present: total - absent,
      absent: absent,
      total: total,
      fromPortal: fromPortal,
    );

    test('worst first, and nothing with a clean record', () {
      final List<CourseAttendance> rows = absencesBySubject(<CourseAttendance>[
        subject('A 1', 2),
        subject('B 2', 0),
        subject('C 3', 7),
      ]);

      expect(rows.map((CourseAttendance row) => row.courseCode), <String>[
        'C 3',
        'A 1',
      ]);
      expect(
        rows.any((CourseAttendance row) => row.courseCode == 'B 2'),
        isFalse,
        reason: 'a subject with nothing missed is not news on this screen',
      );
    });

    test('ties keep a stable order between syncs', () {
      final List<CourseAttendance> rows = absencesBySubject(<CourseAttendance>[
        subject('Z 9', 3),
        subject('A 1', 3),
      ]);
      expect(rows.first.courseCode, 'A 1');
    });

    test('the rows add up to the figure they break down', () {
      // The one thing a breakdown must never do is disagree with the total
      // above it. Both read the portal's own rows, and ignore the app's own
      // count of a subject the portal left out of its summary.
      final List<CourseAttendance> subjects = <CourseAttendance>[
        subject('A 1', 4),
        subject('B 2', 1),
        subject('C 3', 6, fromPortal: false),
      ];

      final double shown = absencesBySubject(subjects)
          .fold(0, (double sum, CourseAttendance row) => sum + row.absences);
      expect(shown, overallAttendance(subjects).absences);
      expect(shown, 5);
    });

    test('with no portal rows at all, the app\'s own count is the list', () {
      final List<CourseAttendance> rows = absencesBySubject(<CourseAttendance>[
        subject('A 1', 2, fromPortal: false),
        subject('B 2', 3, fromPortal: false),
      ]);
      expect(rows, hasLength(2));
      expect(rows.first.courseCode, 'B 2');
    });
  });

  group('the register for one day', () {
    ResolvedDay dayOf(List<AttendanceStatus> marks) => ResolvedDay(
      date: DateTime(2026, 10, 5),
      state: DayState.classes,
      lessons: <ResolvedLesson>[
        for (final (int i, AttendanceStatus mark) in marks.indexed)
          ResolvedLesson(
            key: 'lesson-$i',
            date: DateTime(2026, 10, 5),
            start: LocalTime(8 + i, 0),
            end: LocalTime(9 + i, 20),
            subject: 'Subject $i',
            type: LessonType.lecture,
            courseCode: 'S $i',
            attendance: AttendanceMark(status: mark),
          ),
      ],
    );

    test('counts what the teachers filled in', () {
      final DayRegister register = registerFor(
        dayOf(<AttendanceStatus>[
          AttendanceStatus.present,
          AttendanceStatus.late,
          AttendanceStatus.absent,
        ]),
      );

      expect(register.total, 3);
      expect(register.marked, 3);
      // Late is not an absence — the portal keeps the two apart and so does
      // every figure in this app.
      expect(register.attended, 2);
      expect(register.absent, 1);
      expect(register.hasMissed, isTrue);
    });

    test('a day nobody has marked is a state, not a zero', () {
      final DayRegister register = registerFor(
        dayOf(<AttendanceStatus>[
          AttendanceStatus.notMarked,
          AttendanceStatus.notMarked,
        ]),
      );

      expect(register.isUnmarked, isTrue);
      expect(register.hasMissed, isFalse);
      expect(register.total, 2);
    });

    test('a half-marked day is neither', () {
      final DayRegister register = registerFor(
        dayOf(<AttendanceStatus>[
          AttendanceStatus.present,
          AttendanceStatus.notMarked,
        ]),
      );

      expect(register.isUnmarked, isFalse);
      expect(register.marked, 1);
      expect(register.total, 2);
    });
  });
}
