import '../../domain/academic_period.dart';
import '../../domain/models.dart';

/// Turns Supabase rows into domain models.
///
/// Every field is read defensively: a row with an unexpected shape should cost
/// one lesson, not the whole timetable. The domain types are the authority on
/// what a value means, so parsing lives here and nowhere else.
abstract final class Rows {
  static String _text(Object? value) => value?.toString() ?? '';

  static String? _textOrNull(Object? value) {
    final String text = _text(value).trim();
    return text.isEmpty ? null : text;
  }

  /// Postgres `time` comes back as `08:00:00`.
  static LocalTime _time(Object? value) =>
      LocalTime.tryParse(_text(value)) ?? const LocalTime(0, 0);

  /// Postgres `date` comes back as `2026-10-05`; `timestamptz` as ISO 8601.
  static DateTime _date(Object? value) =>
      DateTime.tryParse(_text(value))?.toLocal() ?? DateTime(1970);

  /// Date-only, with the time deliberately discarded.
  static DateTime _dateOnly(Object? value) {
    final DateTime parsed = _date(value);
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static Course course(Map<String, dynamic> row) => Course(
    id: _text(row['id']),
    shortName: _text(row['short_name']),
    title: _text(row['title']),
    // Null for students: the column is not granted to them.
    joinCode: _textOrNull(row['join_code']),
    hasSubgroups: row['has_subgroups'] == true,
    archived: row['archived'] == true,
    studentCount: row['student_count'] is int
        ? row['student_count'] as int
        : int.tryParse(_text(row['student_count'])),
    updatedAt: _date(row['updated_at']),
  );

  static AcademicPeriod period(Map<String, dynamic> row) => AcademicPeriod(
    id: _text(row['id']),
    semesterId: _textOrNull(row['semester_id']),
    kind: PeriodKind.parse(_textOrNull(row['kind'])),
    name: _text(row['name']),
    startDate: _date(row['start_date']),
    endDate: _date(row['end_date']),
  );

  static Semester semester(Map<String, dynamic> row) => Semester(
    id: _text(row['id']),
    name: _text(row['name']),
    startDate: _dateOnly(row['start_date']),
    endDate: _dateOnly(row['end_date']),
    week1IsOdd: row['week1_is_odd'] != false,
    isCurrent: row['is_current'] == true,
  );

  static Holiday holiday(Map<String, dynamic> row) => Holiday(
    id: _text(row['id']),
    semesterId: _textOrNull(row['semester_id']),
    name: _text(row['name']),
    startDate: _dateOnly(row['start_date']),
    endDate: _dateOnly(row['end_date']),
  );

  static BellPeriod bellPeriod(Map<String, dynamic> row) => BellPeriod(
    number: row['number'] is int ? row['number'] as int : 0,
    start: _time(row['start_time']),
    end: _time(row['end_time']),
  );

  static Lesson lesson(Map<String, dynamic> row) => Lesson(
    id: _text(row['id']),
    courseId: _text(row['course_id']),
    weekday: row['weekday'] is int ? row['weekday'] as int : 1,
    start: _time(row['start_time']),
    end: _time(row['end_time']),
    subject: _text(row['subject']),
    type: LessonType.parse(_textOrNull(row['type'])),
    room: _textOrNull(row['room']),
    building: _textOrNull(row['building']),
    teacher: _textOrNull(row['teacher']),
    week: WeekParity.tryParse(_textOrNull(row['week'])) ?? WeekParity.all,
    subgroup: row['subgroup'] is int ? row['subgroup'] as int : Subgroup.all,
    notes: _textOrNull(row['notes']),
  );

  static LessonChange change(Map<String, dynamic> row) => LessonChange(
    id: _text(row['id']),
    courseId: _text(row['course_id']),
    date: _dateOnly(row['date']),
    kind: switch (_text(row['kind'])) {
      'cancelled' => ChangeKind.cancelled,
      'extra' => ChangeKind.extra,
      _ => ChangeKind.modified,
    },
    lessonId: _textOrNull(row['lesson_id']),
    newStart: row['new_start_time'] == null
        ? null
        : LocalTime.tryParse(_text(row['new_start_time'])),
    newEnd: row['new_end_time'] == null
        ? null
        : LocalTime.tryParse(_text(row['new_end_time'])),
    newSubject: _textOrNull(row['new_subject']),
    newType: row['new_type'] == null
        ? null
        : LessonType.parse(_text(row['new_type'])),
    newRoom: _textOrNull(row['new_room']),
    newBuilding: _textOrNull(row['new_building']),
    newTeacher: _textOrNull(row['new_teacher']),
    subgroup: row['subgroup'] is int ? row['subgroup'] as int : Subgroup.all,
    note: _textOrNull(row['note']),
    createdAt: _date(row['created_at']),
  );

  static Announcement announcement(Map<String, dynamic> row) => Announcement(
    id: _text(row['id']),
    title: _text(row['title']),
    body: _text(row['body']),
    courseIds: row['course_ids'] is List
        ? (row['course_ids'] as List<Object?>)
              .map(_text)
              .toList(growable: false)
        : null,
    createdAt: _date(row['created_at']),
  );
}
