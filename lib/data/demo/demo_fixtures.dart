import '../../domain/models.dart';

/// Realistic sample data.
///
/// Readme §4.7 forbids placeholder content — no "Lesson 1 / Teacher 1". These
/// are the subjects, rooms and names a real second-year computer science group
/// would actually see, so the app can be judged on how it looks with real data.
abstract final class DemoFixtures {
  static const String courseId = 'course-cs-2a';

  static Course course(DateTime now) => Course(
    id: courseId,
    shortName: 'CS-2A',
    title: 'Computer Science · Year 2 · Group A',
    hasSubgroups: true,
    updatedAt: now,
  );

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
    String? room,
    String? teacher,
    LessonType type = LessonType.lecture,
    String? building,
    String? notes,
    String key = 'demo',
  }) => ResolvedLesson(
    key: key,
    date: date,
    start: start,
    end: end,
    subject: subject,
    type: type,
    room: room,
    building: building,
    teacher: teacher,
    notes: notes,
    source: Lesson(
      id: key,
      courseId: courseId,
      weekday: date.weekday,
      start: start,
      end: end,
      subject: subject,
      type: type,
      room: room,
      building: building,
      teacher: teacher,
    ),
  );

  /// The same lesson, cancelled, with the admin's note.
  static ResolvedLesson cancelled(ResolvedLesson base, {String? note}) =>
      base.copyWith(
        change: LessonChange(
          id: '${base.key}-cancelled',
          courseId: courseId,
          date: base.date,
          kind: ChangeKind.cancelled,
          lessonId: base.key,
          note: note,
          createdAt: base.date,
        ),
      );

  /// The same lesson, moved to another room.
  static ResolvedLesson movedRoom(
    ResolvedLesson base, {
    required String newRoom,
    String? note,
  }) => base.copyWith(
    room: newRoom,
    change: LessonChange(
      id: '${base.key}-moved',
      courseId: courseId,
      date: base.date,
      kind: ChangeKind.modified,
      lessonId: base.key,
      newRoom: newRoom,
      note: note,
      createdAt: base.date,
    ),
  );

  /// A lesson the admin added for one date only.
  static ResolvedLesson extra({
    required DateTime date,
    required String subject,
    required LocalTime start,
    required LocalTime end,
    String? room,
    String? teacher,
    String? note,
    LessonType type = LessonType.seminar,
  }) => ResolvedLesson(
    key: 'extra-$subject',
    date: date,
    start: start,
    end: end,
    subject: subject,
    type: type,
    room: room,
    teacher: teacher,
    change: LessonChange(
      id: 'extra-$subject',
      courseId: courseId,
      date: date,
      kind: ChangeKind.extra,
      note: note,
      createdAt: date,
    ),
  );

  /// A believable weekday for the gallery and for widget tests.
  static List<ResolvedLesson> sampleDay(DateTime date) => <ResolvedLesson>[
    lesson(
      key: 'linear-algebra',
      date: date,
      subject: 'Linear Algebra',
      start: const LocalTime(8, 0),
      end: const LocalTime(9, 20),
      room: '204',
      building: 'Main',
      teacher: 'Dr. Elena Vasquez',
    ),
    lesson(
      key: 'data-structures',
      date: date,
      subject: 'Data Structures',
      start: const LocalTime(9, 30),
      end: const LocalTime(10, 50),
      room: '204',
      building: 'Main',
      teacher: 'Prof. Adrian Holt',
    ),
    lesson(
      key: 'data-structures-lab',
      date: date,
      subject: 'Data Structures',
      start: const LocalTime(11, 0),
      end: const LocalTime(12, 20),
      room: 'Lab 3',
      building: 'Science',
      teacher: 'Marcus Reed',
      type: LessonType.lab,
      notes: 'Bring a laptop',
    ),
    lesson(
      key: 'computer-architecture',
      date: date,
      subject: 'Computer Architecture',
      start: const LocalTime(13, 0),
      end: const LocalTime(14, 20),
      room: '206',
      building: 'Main',
      teacher: 'Dr. Priya Nair',
    ),
  ];
}
