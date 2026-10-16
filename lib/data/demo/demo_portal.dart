import '../../domain/dates.dart';
import '../../domain/models.dart';

/// The demo university, in the shape the portal sends.
///
/// Everything is generated **relative to the current date**, so Now and Next
/// are always visible, the semester always contains today, and the exam session
/// is always a few weeks out — whenever the app is opened, and however long
/// after this was written.
///
/// Readme §4.7: demo data must look real. These are the subjects, codes, rooms
/// and teachers a real second-year computer science group would have, and the
/// register is filled in the way a real one is — mostly present, the odd
/// absence, and the last fortnight not marked yet because teachers are behind.
abstract final class DemoPortal {
  /// Demo mode takes any username and any password. There is nothing to
  /// protect: the data is made up and never leaves the phone.
  static const StudentProfile student = StudentProfile(
    username: 'demo',
    name: 'Shahzod Karimov',
    group: 'CS-2A',
    programme: 'Computer Science',
    studentId: '210145',
  );

  static const int _daysBefore = 41;
  static const int _daysAfter = 70;

  static Semester semester(DateTime now) {
    final DateTime today = Dates.only(now);
    return Semester(
      id: 'demo',
      name: 'Autumn semester',
      startDate: Dates.addDays(today, -_daysBefore),
      endDate: Dates.addDays(today, _daysAfter),
    );
  }

  /// The whole semester, lesson by lesson, with the register filled in.
  static List<DatedLesson> lessons(DateTime now) {
    final DateTime today = Dates.only(now);
    final Semester term = semester(now);
    final DateTime monday = Dates.startOfWeek(today);
    final DateTime examMonday = Dates.addDays(monday, 7 * 7);
    // A midterm nine days out, so Today's period card has a countdown to show
    // rather than a quiet week. One paper, on a Wednesday, as they are.
    final DateTime midterm = Dates.addDays(monday, 9);

    final List<DatedLesson> lessons = <DatedLesson>[];
    for (int i = 0; ; i++) {
      final DateTime date = Dates.addDays(term.startDate, i);
      if (date.isAfter(term.endDate)) {
        break;
      }
      if (date.weekday == DateTime.sunday) {
        continue;
      }

      // Exam week replaces teaching, as it does in a real semester.
      if (!date.isBefore(examMonday) &&
          date.isBefore(Dates.addDays(examMonday, 6))) {
        lessons.addAll(_examsOn(date, today));
        continue;
      }

      if (Dates.sameDay(date, midterm)) {
        lessons.add(_lessonOn(_midterm, date, today));
        continue;
      }

      for (final _Slot slot in _week[date.weekday] ?? const <_Slot>[]) {
        if (slot.fortnightly && !_isOddWeek(date, term)) {
          continue;
        }
        lessons.add(_lessonOn(slot, date, today));
      }
    }
    return List<DatedLesson>.unmodifiable(lessons);
  }

  static List<CourseAttendance> attendance(DateTime now) =>
      summariseAttendance(lessons(now));

  /// Marks for the subjects that have had a midterm, and nothing for the rest.
  /// A screen has to look right half-filled, which is how it will spend most
  /// of the semester.
  static List<CourseGrades> grades(DateTime now) {
    final DateTime midterm = Dates.addDays(Dates.only(now), -12);
    return List<CourseGrades>.unmodifiable(<CourseGrades>[
      CourseGrades(
        courseCode: 'CS 201',
        courseName: 'Data Structures',
        score: 38,
        max: 40,
        entries: <GradeEntry>[
          GradeEntry(
            title: 'Midterm',
            score: 38,
            max: 40,
            weight: 0.4,
            date: midterm,
          ),
        ],
      ),
      CourseGrades(
        courseCode: 'MATH 201',
        courseName: 'Linear Algebra',
        score: 31,
        max: 40,
        entries: <GradeEntry>[
          GradeEntry(
            title: 'Midterm',
            score: 31,
            max: 40,
            weight: 0.4,
            date: midterm,
          ),
        ],
      ),
      const CourseGrades(
        courseCode: 'ENG 201',
        courseName: 'Academic English',
        letter: 'A',
      ),
      CourseGrades(
        courseCode: 'CS 205',
        courseName: 'Operating Systems',
        entries: <GradeEntry>[
          GradeEntry(title: 'Lab 1', score: 9, max: 10, date: midterm),
          GradeEntry(
            title: 'Lab 2',
            score: 10,
            max: 10,
            date: Dates.addDays(midterm, 7),
          ),
          const GradeEntry(title: 'Midterm', max: 40, weight: 0.4),
        ],
      ),
    ]);
  }

  // --- the weekly pattern it is all expanded from --------------------------

  static DatedLesson _lessonOn(_Slot slot, DateTime date, DateTime today) =>
      DatedLesson(
        date: date,
        start: slot.start,
        end: slot.end,
        subject: slot.subject,
        courseCode: slot.code,
        type: slot.type,
        typeLabel: slot.label,
        room: slot.room,
        teacher: slot.teacher,
        isShared: slot.shared,
        isRecitation: slot.recitation,
        attendance: _markFor(date, slot.start, today, slot.subject),
      );

  static List<DatedLesson> _examsOn(DateTime date, DateTime today) {
    final List<_Slot> slots = _exams[date.weekday] ?? const <_Slot>[];
    return <DatedLesson>[
      for (final _Slot slot in slots) _lessonOn(slot, date, today),
    ];
  }

  /// The register, as a real one looks.
  ///
  /// Nothing ahead of now is marked. The last fortnight is only half marked,
  /// because that is how far behind a department usually is. Further back
  /// everything is filled in, mostly present, with the occasional absence —
  /// and it is stable from launch to launch, because it is derived from the
  /// lesson rather than rolled.
  static AttendanceMark? _markFor(
    DateTime date,
    LocalTime start,
    DateTime today,
    String subject,
  ) {
    final int daysAgo = Dates.between(date, today);
    if (daysAgo < 0) {
      return null;
    }

    final int roll = _hash('${Dates.key(date)}|${start.format()}|$subject') % 100;
    if (daysAgo <= 14 && roll % 3 == 0) {
      return null;
    }
    if (roll < 6) {
      return AttendanceMark(
        status: AttendanceStatus.absent,
        note: roll == 0 ? 'Told the dean' : null,
      );
    }
    if (roll < 11) {
      return const AttendanceMark(status: AttendanceStatus.late);
    }
    if (roll < 14) {
      return const AttendanceMark(status: AttendanceStatus.excused);
    }
    return const AttendanceMark(status: AttendanceStatus.present);
  }

  /// FNV-1a, so the demo looks the same on every launch rather than reshuffling
  /// its own history each time the app starts.
  static int _hash(String value) {
    int hash = 0x811c9dc5;
    for (final int unit in value.codeUnits) {
      hash = (hash ^ unit) * 0x01000193 & 0x7fffffff;
    }
    return hash;
  }

  static bool _isOddWeek(DateTime date, Semester term) {
    final int week =
        Dates.between(
          Dates.startOfWeek(term.startDate),
          Dates.startOfWeek(date),
        ) ~/
        7;
    return week.isEven;
  }

  static const Map<int, List<_Slot>> _week = <int, List<_Slot>>{
    DateTime.monday: <_Slot>[
      _Slot('MATH 201', 'Linear Algebra', LocalTime(8, 0), LocalTime(9, 20), '204',
          'Dr. Elena Vasquez'),
      _Slot('CS 201', 'Data Structures', LocalTime(9, 30), LocalTime(10, 50), '204',
          'Prof. Adrian Holt'),
      _Slot('CS 201', 'Data Structures', LocalTime(11, 0), LocalTime(12, 20), 'Lab 3',
          'Marcus Reed', type: LessonType.lab),
    ],
    DateTime.tuesday: <_Slot>[
      _Slot('MATH 203', 'Discrete Mathematics', LocalTime(9, 30), LocalTime(10, 50), '206',
          'Dr. Samuel Osei'),
      _Slot('MATH 203', 'Discrete Mathematics', LocalTime(11, 0), LocalTime(12, 20), '206',
          'Dr. Samuel Osei', type: LessonType.seminar),
      _Slot('ENG 201', 'Academic English', LocalTime(13, 0), LocalTime(14, 20), '101',
          'Johanna Lindqvist', type: LessonType.practice),
    ],
    DateTime.wednesday: <_Slot>[
      _Slot('CS 203', 'Computer Architecture', LocalTime(8, 0), LocalTime(9, 20), '204',
          'Dr. Priya Nair'),
      _Slot('CS 203', 'Computer Architecture', LocalTime(9, 30), LocalTime(10, 50), 'Lab 3',
          'Dr. Priya Nair', type: LessonType.lab, fortnightly: true),
      _Slot('MATH 201', 'Linear Algebra', LocalTime(11, 0), LocalTime(12, 20), '204',
          'Dr. Elena Vasquez', type: LessonType.seminar),
      _Slot('MATH 201', 'Linear Algebra', LocalTime(14, 30), LocalTime(15, 50), '208',
          'Dr. Elena Vasquez', type: LessonType.practice, recitation: true),
    ],
    DateTime.thursday: <_Slot>[
      _Slot('CS 205', 'Operating Systems', LocalTime(9, 30), LocalTime(10, 50), '312',
          'Prof. Adrian Holt'),
      _Slot('CS 205', 'Operating Systems', LocalTime(11, 0), LocalTime(12, 20), 'Lab 4',
          'Marcus Reed', type: LessonType.lab),
    ],
    DateTime.friday: <_Slot>[
      _Slot('MATH 203', 'Discrete Mathematics', LocalTime(8, 0), LocalTime(9, 20), '206',
          'Dr. Samuel Osei'),
      _Slot('CS 201', 'Data Structures', LocalTime(9, 30), LocalTime(10, 50), '204',
          'Prof. Adrian Holt', type: LessonType.seminar),
      _Slot('PE 101', 'Physical Education', LocalTime(11, 0), LocalTime(12, 20), 'Sports hall',
          'Johanna Lindqvist', type: LessonType.practice, shared: true),
    ],
    DateTime.saturday: <_Slot>[
      _Slot('CS 205', 'Operating Systems', LocalTime(9, 30), LocalTime(10, 50), '312',
          'Prof. Adrian Holt', type: LessonType.seminar),
    ],
  };

  /// The midterm paper, nine days out.
  static const _Slot _midterm = _Slot(
    'CS 201',
    'Data Structures',
    LocalTime(9, 0),
    LocalTime(10, 30),
    'Hall A',
    'Prof. Adrian Holt',
    type: LessonType.exam,
    label: 'Midterm',
  );

  static const Map<int, List<_Slot>> _exams = <int, List<_Slot>>{
    DateTime.monday: <_Slot>[
      _Slot('CS 201', 'Data Structures', LocalTime(9, 0), LocalTime(11, 0), 'Hall A',
          'Prof. Adrian Holt', type: LessonType.exam),
    ],
    DateTime.wednesday: <_Slot>[
      _Slot('MATH 201', 'Linear Algebra', LocalTime(9, 0), LocalTime(11, 0), 'Hall A',
          'Dr. Elena Vasquez', type: LessonType.exam),
    ],
    DateTime.friday: <_Slot>[
      _Slot('CS 205', 'Operating Systems', LocalTime(9, 0), LocalTime(11, 0), 'Hall B',
          'Prof. Adrian Holt', type: LessonType.exam),
    ],
  };
}

/// One slot in the weekly pattern the demo semester is expanded from.
class _Slot {
  const _Slot(
    this.code,
    this.subject,
    this.start,
    this.end,
    this.room,
    this.teacher, {
    this.type = LessonType.lecture,
    this.label,
    this.fortnightly = false,
    this.shared = false,
    this.recitation = false,
  });

  final String code;
  final String subject;
  final LocalTime start;
  final LocalTime end;
  final String room;
  final String teacher;
  final LessonType type;

  /// The portal's own short label, when it has one worth carrying — it is what
  /// tells a midterm from a final.
  final String? label;

  /// Runs every other week, as a lab often does.
  final bool fortnightly;
  final bool shared;
  final bool recitation;
}
