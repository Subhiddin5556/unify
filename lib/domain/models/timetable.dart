import 'package:meta/meta.dart';

import '../local_time.dart';
import 'enums.dart';

/// One lesson in the **weekly** timetable: it repeats every week, optionally
/// only on odd or even weeks, and optionally only for one subgroup.
///
/// This is the first of the two layers described in readme §7. The other is
/// [LessonChange], which overrides a single date.
@immutable
final class Lesson {
  const Lesson({
    required this.id,
    required this.courseId,
    required this.weekday,
    required this.start,
    required this.end,
    required this.subject,
    this.type = LessonType.lecture,
    this.room,
    this.building,
    this.teacher,
    this.week = WeekParity.all,
    this.subgroup = Subgroup.all,
    this.notes,
  });

  final String id;
  final String courseId;

  /// 1 = Monday … 7 = Sunday.
  final int weekday;

  final LocalTime start;
  final LocalTime end;
  final String subject;
  final LessonType type;
  final String? room;
  final String? building;
  final String? teacher;
  final WeekParity week;

  /// 0 = the whole group.
  final int subgroup;

  final String? notes;

  Duration get duration =>
      Duration(minutes: minutesBetween(start, end));

  /// Identifies the same slot across a re-import: the import diff matches
  /// lessons by day + start time + week + subgroup, and the same slot with
  /// different details counts as "changed".
  String get slotKey => '$courseId|$weekday|${start.format()}|${week.name}|$subgroup';

  Lesson copyWith({
    String? id,
    String? courseId,
    int? weekday,
    LocalTime? start,
    LocalTime? end,
    String? subject,
    LessonType? type,
    String? room,
    String? building,
    String? teacher,
    WeekParity? week,
    int? subgroup,
    String? notes,
  }) => Lesson(
    id: id ?? this.id,
    courseId: courseId ?? this.courseId,
    weekday: weekday ?? this.weekday,
    start: start ?? this.start,
    end: end ?? this.end,
    subject: subject ?? this.subject,
    type: type ?? this.type,
    room: room ?? this.room,
    building: building ?? this.building,
    teacher: teacher ?? this.teacher,
    week: week ?? this.week,
    subgroup: subgroup ?? this.subgroup,
    notes: notes ?? this.notes,
  );

  /// Everything a student can see, ignoring [id] — used by the import diff to
  /// decide whether a slot really changed.
  bool sameContentAs(Lesson other) =>
      subject == other.subject &&
      type == other.type &&
      end == other.end &&
      room == other.room &&
      building == other.building &&
      teacher == other.teacher &&
      notes == other.notes;

  @override
  bool operator ==(Object other) =>
      other is Lesson &&
      other.id == id &&
      other.courseId == courseId &&
      other.weekday == weekday &&
      other.start == start &&
      other.end == end &&
      other.subject == subject &&
      other.type == type &&
      other.room == room &&
      other.building == building &&
      other.teacher == teacher &&
      other.week == week &&
      other.subgroup == subgroup &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(
    id,
    courseId,
    weekday,
    start,
    end,
    subject,
    type,
    room,
    building,
    teacher,
    week,
    subgroup,
    notes,
  );

  @override
  String toString() =>
      'Lesson($subject, ${start.format()}–${end.format()}, day $weekday, '
      '${week.name}, subgroup $subgroup)';
}

/// An override for a **single date**: a lesson cancelled, a lesson modified
/// (room, time, teacher or subject), or an extra lesson added.
///
/// [lessonId] is null exactly when [kind] is [ChangeKind.extra].
@immutable
final class LessonChange {
  const LessonChange({
    required this.id,
    required this.courseId,
    required this.date,
    required this.kind,
    this.lessonId,
    this.newStart,
    this.newEnd,
    this.newSubject,
    this.newType,
    this.newRoom,
    this.newBuilding,
    this.newTeacher,
    this.subgroup = Subgroup.all,
    this.note,
    required this.createdAt,
  });

  final String id;
  final String courseId;

  /// Date-only; the time of day is always ignored.
  final DateTime date;

  final ChangeKind kind;

  /// The weekly lesson this overrides. Null for [ChangeKind.extra].
  final String? lessonId;

  final LocalTime? newStart;
  final LocalTime? newEnd;
  final String? newSubject;
  final LessonType? newType;
  final String? newRoom;
  final String? newBuilding;
  final String? newTeacher;

  /// Which subgroup an extra lesson is for. Ignored for the other kinds, which
  /// inherit the subgroup of the lesson they point at.
  final int subgroup;

  /// The admin's note, shown wherever the change is shown.
  final String? note;

  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is LessonChange &&
      other.id == id &&
      other.courseId == courseId &&
      other.date == date &&
      other.kind == kind &&
      other.lessonId == lessonId &&
      other.newStart == newStart &&
      other.newEnd == newEnd &&
      other.newSubject == newSubject &&
      other.newType == newType &&
      other.newRoom == newRoom &&
      other.newBuilding == newBuilding &&
      other.newTeacher == newTeacher &&
      other.subgroup == subgroup &&
      other.note == note;

  @override
  int get hashCode => Object.hash(
    id,
    courseId,
    date,
    kind,
    lessonId,
    newStart,
    newEnd,
    newSubject,
    newType,
    newRoom,
    newBuilding,
    newTeacher,
    subgroup,
    note,
  );

  @override
  String toString() => 'LessonChange(${kind.name}, $date, lesson $lessonId)';
}

/// One period of the university's bell schedule. The editor offers these so an
/// admin rarely has to type a time, and the import warns when a lesson's times
/// don't match any of them.
@immutable
final class BellPeriod {
  const BellPeriod({
    required this.number,
    required this.start,
    required this.end,
  });

  final int number;
  final LocalTime start;
  final LocalTime end;

  @override
  bool operator ==(Object other) =>
      other is BellPeriod &&
      other.number == number &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(number, start, end);

  @override
  String toString() => 'Bell $number (${start.format()}–${end.format()})';
}
