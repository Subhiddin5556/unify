import '../../domain/models.dart';

/// Realistic sample lessons, for the design gallery and for widget tests.
///
/// Readme §4.7 forbids placeholder content — no "Lesson 1 / Teacher 1". These
/// are the subjects, codes, rooms and names a real second-year computer science
/// group would see, so a component can be judged on how it looks with real
/// data.
abstract final class DemoFixtures {
  static const List<String> teachers = <String>[
    'Dr. Elena Vasquez',
    'Prof. Adrian Holt',
    'Dr. Priya Nair',
    'Marcus Reed',
    'Dr. Samuel Osei',
    'Johanna Lindqvist',
  ];

  /// A plain, unremarkable lesson.
  static ResolvedLesson lesson({
    required DateTime date,
    required String subject,
    required LocalTime start,
    required LocalTime end,
    String? code,
    String? room,
    String? teacher,
    LessonType type = LessonType.lecture,
    AttendanceStatus status = AttendanceStatus.notMarked,
    String? note,
    bool isShared = false,
    bool isRecitation = false,
    bool isCancelled = false,
    bool isNew = false,
    String? previousRoom,
    LocalTime? previousStart,
  }) {
    final DatedLesson source = DatedLesson(
      date: date,
      start: start,
      end: end,
      subject: subject,
      courseCode: code,
      type: type,
      room: room,
      teacher: teacher,
      isShared: isShared,
      isRecitation: isRecitation,
      attendance: status == AttendanceStatus.notMarked && note == null
          ? null
          : AttendanceMark(status: status, note: note),
      isCancelled: isCancelled,
      isNew: isNew,
      previousRoom: previousRoom,
      previousStart: previousStart,
    );
    return resolved(source);
  }

  /// A portal lesson, as `resolveDay` would hand it to a screen.
  static ResolvedLesson resolved(DatedLesson source) => ResolvedLesson(
    key: source.slotKey,
    date: source.date,
    start: source.start,
    end: source.end,
    subject: source.subject,
    courseCode: source.courseCode,
    type: source.type,
    typeLabel: source.typeLabel,
    room: source.room,
    teacher: source.teacher,
    isShared: source.isShared,
    isRecitation: source.isRecitation,
    attendance: source.attendance,
    source: source,
  );

  /// The same lesson, dropped from the timetable since the last sync.
  static ResolvedLesson cancelled(ResolvedLesson base) =>
      resolved(base.source!.copyWith(isCancelled: true));

  /// The same lesson, in a different room from the one it was in.
  static ResolvedLesson movedRoom(
    ResolvedLesson base, {
    required String newRoom,
  }) {
    final DatedLesson was = base.source!;
    return lesson(
      date: was.date,
      subject: was.subject,
      code: was.courseCode,
      start: was.start,
      end: was.end,
      room: newRoom,
      teacher: was.teacher,
      type: was.type,
      previousRoom: was.room,
    );
  }

  /// A lesson that was not on the timetable at the last sync.
  static ResolvedLesson added({
    required DateTime date,
    required String subject,
    required LocalTime start,
    required LocalTime end,
    String? code,
    String? room,
    String? teacher,
    LessonType type = LessonType.seminar,
  }) => lesson(
    date: date,
    subject: subject,
    code: code,
    start: start,
    end: end,
    room: room,
    teacher: teacher,
    type: type,
    isNew: true,
  );

  /// A believable weekday.
  static List<ResolvedLesson> sampleDay(DateTime date) => <ResolvedLesson>[
    lesson(
      date: date,
      code: 'MATH 201',
      subject: 'Linear Algebra',
      start: const LocalTime(8, 0),
      end: const LocalTime(9, 20),
      room: '204',
      teacher: 'Dr. Elena Vasquez',
      status: AttendanceStatus.present,
    ),
    lesson(
      date: date,
      code: 'CS 201',
      subject: 'Data Structures',
      start: const LocalTime(9, 30),
      end: const LocalTime(10, 50),
      room: '204',
      teacher: 'Prof. Adrian Holt',
    ),
    lesson(
      date: date,
      code: 'CS 201',
      subject: 'Data Structures',
      start: const LocalTime(11, 0),
      end: const LocalTime(12, 20),
      room: 'Lab 3',
      teacher: 'Marcus Reed',
      type: LessonType.lab,
    ),
    lesson(
      date: date,
      code: 'CS 203',
      subject: 'Computer Architecture',
      start: const LocalTime(13, 0),
      end: const LocalTime(14, 20),
      room: '206',
      teacher: 'Dr. Priya Nair',
    ),
  ];
}
