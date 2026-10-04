import '../../domain/academic_period.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';

/// The demo university.
///
/// Everything is generated **relative to the current date**, so Now and Next are
/// always visible and the semester always contains today — whenever the app is
/// opened, and however long after this was written.
///
/// Readme §4.7: demo data must look real. These are the subjects, rooms, teachers
/// and buildings a real second-year computer science group would have.
abstract final class DemoData {
  static const String courseId = 'demo-cs-2a';
  static const String courseIdB = 'demo-cs-2b';

  /// The student code. Readme §12.
  static const String studentCode = 'DEMO26';

  /// The admin code. Readme §12.
  static const String adminCode = 'UNIFYADMIN2026';

  static Course course(DateTime now) => Course(
    id: courseId,
    shortName: 'CS-2A',
    title: 'Computer Science · Year 2 · Group A',
    joinCode: studentCode,
    hasSubgroups: true,
    studentCount: 34,
    updatedAt: now.subtract(const Duration(days: 2)),
  );

  /// A semester that comfortably contains today, so every screen has something
  /// real to show.
  static Semester semester(DateTime now) {
    final DateTime today = Dates.only(now);
    return Semester(
      id: 'demo-semester',
      name: 'Autumn semester',
      startDate: Dates.addDays(today, -41),
      endDate: Dates.addDays(today, 70),
    );
  }

  /// The published academic year, around [now].
  ///
  /// Anchored so a midterm is a fortnight out: the card's whole point is the
  /// countdown, and a demo where nothing is ever approaching shows nothing.
  static List<AcademicPeriod> periods(DateTime now) {
    final DateTime monday = Dates.startOfWeek(Dates.only(now));
    AcademicPeriod make(PeriodKind kind, int fromWeek, int weeks, String name) {
      final DateTime start = Dates.addDays(monday, fromWeek * 7);
      return AcademicPeriod(
        id: 'period-${kind.name}-$fromWeek',
        kind: kind,
        name: name,
        startDate: start,
        endDate: Dates.addDays(start, weeks * 7 - 1),
      );
    }

    return <AcademicPeriod>[
      make(PeriodKind.teaching, -6, 8, 'Teaching'),
      make(PeriodKind.midterm, 2, 1, 'Midterm R/2'),
      make(PeriodKind.teaching, 3, 4, 'Teaching'),
      make(PeriodKind.exams, 7, 2, 'Exam session'),
      make(PeriodKind.review, 9, 1, 'Session wrap-up'),
    ];
  }

  static List<Holiday> holidays(DateTime now) {
    final DateTime today = Dates.only(now);
    // Far enough ahead to be a pleasant fact rather than today's state.
    final DateTime start = Dates.addDays(today, 28);
    return <Holiday>[
      Holiday(
        id: 'demo-holiday',
        name: 'Autumn break',
        startDate: start,
        endDate: Dates.addDays(start, 4),
      ),
    ];
  }

  static const List<BellPeriod> bells = <BellPeriod>[
    BellPeriod(number: 1, start: LocalTime(8, 0), end: LocalTime(9, 20)),
    BellPeriod(number: 2, start: LocalTime(9, 30), end: LocalTime(10, 50)),
    BellPeriod(number: 3, start: LocalTime(11, 0), end: LocalTime(12, 20)),
    BellPeriod(number: 4, start: LocalTime(13, 0), end: LocalTime(14, 20)),
    BellPeriod(number: 5, start: LocalTime(14, 30), end: LocalTime(15, 50)),
    BellPeriod(number: 6, start: LocalTime(16, 0), end: LocalTime(17, 20)),
  ];

  static Lesson _l(
    String id,
    int weekday,
    int startHour,
    int startMinute,
    int endHour,
    int endMinute,
    String subject, {
    LessonType type = LessonType.lecture,
    String? room,
    String? building,
    String? teacher,
    WeekParity week = WeekParity.all,
    int subgroup = Subgroup.all,
    String? notes,
  }) => Lesson(
    id: id,
    courseId: courseId,
    weekday: weekday,
    start: LocalTime(startHour, startMinute),
    end: LocalTime(endHour, endMinute),
    subject: subject,
    type: type,
    room: room,
    building: building,
    teacher: teacher,
    week: week,
    subgroup: subgroup,
    notes: notes,
  );

  /// The weekly timetable. Mon–Sat, with subgroup labs and odd/even weeks, so
  /// every rule in readme §7 is visible without any setup.
  static List<Lesson> lessons() => <Lesson>[
    // Monday
    _l('mon-1', 1, 8, 0, 9, 20, 'Linear Algebra',
        room: '204', building: 'Main', teacher: 'Dr. Elena Vasquez'),
    _l('mon-2', 1, 9, 30, 10, 50, 'Data Structures',
        room: '204', building: 'Main', teacher: 'Prof. Adrian Holt'),
    _l('mon-3a', 1, 11, 0, 12, 20, 'Data Structures',
        type: LessonType.lab, room: 'Lab 3', building: 'Science',
        teacher: 'Marcus Reed', subgroup: 1, notes: 'Bring a laptop'),
    _l('mon-3b', 1, 11, 0, 12, 20, 'Data Structures',
        type: LessonType.lab, room: 'Lab 4', building: 'Science',
        teacher: 'Marcus Reed', subgroup: 2, notes: 'Bring a laptop'),
    // Tuesday
    _l('tue-1', 2, 9, 30, 10, 50, 'Discrete Mathematics',
        room: '206', building: 'Main', teacher: 'Dr. Samuel Osei'),
    _l('tue-2', 2, 11, 0, 12, 20, 'Discrete Mathematics',
        type: LessonType.seminar, room: '206', building: 'Main',
        teacher: 'Dr. Samuel Osei'),
    _l('tue-3a', 2, 13, 0, 14, 20, 'Academic English',
        type: LessonType.practice, room: '101', building: 'Main',
        teacher: 'Johanna Lindqvist', subgroup: 1),
    _l('tue-3b', 2, 14, 30, 15, 50, 'Academic English',
        type: LessonType.practice, room: '101', building: 'Main',
        teacher: 'Johanna Lindqvist', subgroup: 2),
    // Wednesday — the odd/even pair
    _l('wed-1', 3, 8, 0, 9, 20, 'Computer Architecture',
        room: '204', building: 'Main', teacher: 'Dr. Priya Nair'),
    _l('wed-2odd', 3, 9, 30, 10, 50, 'Computer Architecture',
        type: LessonType.lab, room: 'Lab 3', building: 'Science',
        teacher: 'Dr. Priya Nair', week: WeekParity.odd),
    _l('wed-2even', 3, 9, 30, 10, 50, 'Operating Systems',
        type: LessonType.seminar, room: '312', building: 'Science',
        teacher: 'Prof. Adrian Holt', week: WeekParity.even),
    _l('wed-3', 3, 11, 0, 12, 20, 'Linear Algebra',
        type: LessonType.seminar, room: '204', building: 'Main',
        teacher: 'Dr. Elena Vasquez'),
    // Thursday
    _l('thu-1', 4, 9, 30, 10, 50, 'Operating Systems',
        room: '312', building: 'Science', teacher: 'Prof. Adrian Holt'),
    _l('thu-2a', 4, 11, 0, 12, 20, 'Operating Systems',
        type: LessonType.lab, room: 'Lab 4', building: 'Science',
        teacher: 'Marcus Reed', subgroup: 1),
    _l('thu-2b', 4, 13, 0, 14, 20, 'Operating Systems',
        type: LessonType.lab, room: 'Lab 4', building: 'Science',
        teacher: 'Marcus Reed', subgroup: 2),
    // Friday
    _l('fri-1', 5, 8, 0, 9, 20, 'Discrete Mathematics',
        room: '206', building: 'Main', teacher: 'Dr. Samuel Osei'),
    _l('fri-2', 5, 9, 30, 10, 50, 'Data Structures',
        type: LessonType.seminar, room: '204', building: 'Main',
        teacher: 'Prof. Adrian Holt'),
    _l('fri-3', 5, 11, 0, 12, 20, 'Physical Education',
        type: LessonType.practice, room: 'Gym', building: 'Sports',
        teacher: 'Coach Daniel Ferreira', notes: 'Meet at the north entrance'),
    // Saturday — every other week
    _l('sat-1', 6, 9, 30, 10, 50, 'Research Methods',
        room: '206', building: 'Main', teacher: 'Dr. Samuel Osei',
        week: WeekParity.odd),
  ];

  /// The first upcoming date, today included, that actually has lessons.
  ///
  /// Sunday has none, so a change pinned blindly to "tomorrow" would sometimes
  /// land on an empty day and the demo would look broken.
  static DateTime _nextTeachingDay(DateTime from, {int skip = 0}) {
    DateTime day = Dates.only(from);
    int seen = 0;
    for (int i = 0; i < 14; i++) {
      if (day.weekday != DateTime.sunday) {
        if (seen == skip) {
          return day;
        }
        seen++;
      }
      day = Dates.addDays(day, 1);
    }
    return Dates.only(from);
  }

  /// A cancellation and a room change, on days that definitely have lessons.
  static List<LessonChange> changes(DateTime now) {
    final DateTime first = _nextTeachingDay(now);
    final DateTime second = _nextTeachingDay(now, skip: 1);

    final Lesson? toCancel = _firstLessonOn(first);
    final Lesson? toMove = _firstLessonOn(second);

    return <LessonChange>[
      if (toCancel != null)
        LessonChange(
          id: 'demo-cancel',
          courseId: courseId,
          date: first,
          kind: ChangeKind.cancelled,
          lessonId: toCancel.id,
          note: 'Dr. Vasquez is at a conference. Reading posted online.',
          createdAt: now.subtract(const Duration(hours: 20)),
        ),
      if (toMove != null)
        LessonChange(
          id: 'demo-room',
          courseId: courseId,
          date: second,
          kind: ChangeKind.modified,
          lessonId: toMove.id,
          newRoom: '311',
          note: 'The usual room is being repainted.',
          createdAt: now.subtract(const Duration(hours: 4)),
        ),
    ];
  }

  static Lesson? _firstLessonOn(DateTime date) {
    final List<Lesson> onDay = lessons()
        .where((Lesson l) => l.weekday == date.weekday)
        .toList(growable: false);
    return onDay.isEmpty ? null : onDay.first;
  }

  static List<Announcement> announcements(DateTime now) => <Announcement>[
    Announcement(
      id: 'a1',
      title: 'Library opens an hour earlier',
      body:
          'From Monday the main library opens at 07:00 on weekdays, so the '
          'reading rooms are available before the first class.',
      // null means everyone.
      createdAt: now.subtract(const Duration(days: 1, hours: 3)),
    ),
    Announcement(
      id: 'a2',
      title: 'Midterm week is confirmed',
      body:
          'Midterms run in week 9. Individual times will be posted by each '
          'department, and your timetable will update automatically.',
      courseIds: <String>[courseId],
      createdAt: now.subtract(const Duration(days: 4)),
    ),
    Announcement(
      id: 'a3',
      title: 'Lab 3 computers have been upgraded',
      body:
          'The machines in Lab 3 now run the new toolchain. If a project will '
          'not build, pull the latest setup script first.',
      courseIds: <String>[courseId],
      createdAt: now.subtract(const Duration(days: 9)),
    ),
  ];

  static TimetableData timetable(DateTime now) => TimetableData(
    semester: semester(now),
    holidays: holidays(now),
    lessons: lessons(),
    changes: changes(now),
    bellPeriods: bells,
    announcements: announcements(now),
  );
}
