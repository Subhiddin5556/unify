import '../../domain/academic_period.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';

/// JSON for the offline cache.
///
/// Serialisation lives in the data layer on purpose: `lib/domain/` stays plain
/// Dart with no notion of storage. The shapes here are the app's own, not
/// Supabase's — the cache is a mirror of what the app needs, so a column rename
/// upstream is a mapper change, not a cache migration.
abstract final class TimetableCodec {
  /// Bump when a shape here changes. A cache written by an older version is
  /// thrown away and re-synced rather than guessed at.
  /// Bumped to 2 when the academic year joined the cache. A version 1 entry
  /// has no periods in it, so it is discarded rather than read as a year with
  /// nothing in it — which would look exactly like a university that had
  /// scheduled no exams.
  static const int version = 2;

  // --- write ---------------------------------------------------------------

  static Map<String, dynamic> encode({
    required Course course,
    required TimetableData data,
    required List<UpdateItem> updates,
    required DateTime syncedAt,
  }) => <String, dynamic>{
    'version': version,
    'synced_at': syncedAt.toIso8601String(),
    'course': _course(course),
    'semester': data.semester == null ? null : _semester(data.semester!),
    'holidays': data.holidays.map(_holiday).toList(growable: false),
    'periods': data.periods.map(_period).toList(growable: false),
    'bell_periods': data.bellPeriods.map(_bell).toList(growable: false),
    'lessons': data.lessons.map(_lesson).toList(growable: false),
    'changes': data.changes.map(_change).toList(growable: false),
    'announcements': data.announcements.map(_announcement).toList(growable: false),
    'updates': updates.map(_update).toList(growable: false),
  };

  static Map<String, dynamic> _course(Course c) => <String, dynamic>{
    'id': c.id,
    'short_name': c.shortName,
    'title': c.title,
    'has_subgroups': c.hasSubgroups,
    'archived': c.archived,
    'updated_at': c.updatedAt.toIso8601String(),
  };

  static Map<String, dynamic> _semester(Semester s) => <String, dynamic>{
    'id': s.id,
    'name': s.name,
    'start_date': s.startDate.toIso8601String(),
    'end_date': s.endDate.toIso8601String(),
    'week1_is_odd': s.week1IsOdd,
    'is_current': s.isCurrent,
  };

  static Map<String, dynamic> _holiday(Holiday h) => <String, dynamic>{
    'id': h.id,
    'semester_id': h.semesterId,
    'name': h.name,
    'start_date': h.startDate.toIso8601String(),
    'end_date': h.endDate.toIso8601String(),
  };

  static Map<String, dynamic> _period(AcademicPeriod p) => <String, dynamic>{
    'id': p.id,
    'semester_id': p.semesterId,
    'kind': p.kind.wireName,
    'name': p.name,
    'start_date': p.startDate.toIso8601String(),
    'end_date': p.endDate.toIso8601String(),
  };

  static Map<String, dynamic> _bell(BellPeriod b) => <String, dynamic>{
    'number': b.number,
    'start': b.start.format(),
    'end': b.end.format(),
  };

  static Map<String, dynamic> _lesson(Lesson l) => <String, dynamic>{
    'id': l.id,
    'course_id': l.courseId,
    'weekday': l.weekday,
    'start': l.start.format(),
    'end': l.end.format(),
    'subject': l.subject,
    'type': l.type.name,
    'room': l.room,
    'building': l.building,
    'teacher': l.teacher,
    'week': l.week.name,
    'subgroup': l.subgroup,
    'notes': l.notes,
  };

  static Map<String, dynamic> _change(LessonChange c) => <String, dynamic>{
    'id': c.id,
    'course_id': c.courseId,
    'date': c.date.toIso8601String(),
    'kind': c.kind.name,
    'lesson_id': c.lessonId,
    'new_start': c.newStart?.format(),
    'new_end': c.newEnd?.format(),
    'new_subject': c.newSubject,
    'new_type': c.newType?.name,
    'new_room': c.newRoom,
    'new_building': c.newBuilding,
    'new_teacher': c.newTeacher,
    'subgroup': c.subgroup,
    'note': c.note,
    'created_at': c.createdAt.toIso8601String(),
  };

  static Map<String, dynamic> _announcement(Announcement a) => <String, dynamic>{
    'id': a.id,
    'title': a.title,
    'body': a.body,
    'course_ids': a.courseIds,
    'created_at': a.createdAt.toIso8601String(),
  };

  static Map<String, dynamic> _update(UpdateItem u) => <String, dynamic>{
    'id': u.id,
    'kind': u.kind.name,
    'title': u.title,
    'body': u.body,
    'created_at': u.createdAt.toIso8601String(),
    'date': u.date?.toIso8601String(),
    'course_id': u.courseId,
    'unread': u.unread,
  };

  // --- read ----------------------------------------------------------------

  static String _s(Object? v) => v?.toString() ?? '';
  static String? _sn(Object? v) {
    final String t = _s(v).trim();
    return t.isEmpty ? null : t;
  }

  static int _i(Object? v, [int fallback = 0]) =>
      v is int ? v : int.tryParse(_s(v)) ?? fallback;

  static DateTime _d(Object? v) => DateTime.tryParse(_s(v)) ?? DateTime(1970);

  static DateTime _dateOnly(Object? v) {
    final DateTime p = _d(v);
    return DateTime(p.year, p.month, p.day);
  }

  static LocalTime _t(Object? v) =>
      LocalTime.tryParse(_s(v)) ?? const LocalTime(0, 0);

  static List<Map<String, dynamic>> _list(Object? v) => v is List
      ? v
            .whereType<Map<Object?, Object?>>()
            .map(
              (Map<Object?, Object?> m) => m.map(
                (Object? k, Object? value) =>
                    MapEntry<String, dynamic>(_s(k), value),
              ),
            )
            .toList(growable: false)
      : const <Map<String, dynamic>>[];

  /// Returns null when the payload was written by a different version, so a
  /// stale shape is re-synced rather than misread.
  static CachedTimetable? decode(Map<String, dynamic> json) {
    if (_i(json['version'], -1) != version) {
      return null;
    }
    final Object? courseJson = json['course'];
    if (courseJson is! Map) {
      return null;
    }
    final Map<String, dynamic> c = courseJson.map(
      (Object? k, Object? v) => MapEntry<String, dynamic>(_s(k), v),
    );

    return CachedTimetable(
      syncedAt: _d(json['synced_at']),
      course: Course(
        id: _s(c['id']),
        shortName: _s(c['short_name']),
        title: _s(c['title']),
        hasSubgroups: c['has_subgroups'] == true,
        archived: c['archived'] == true,
        updatedAt: _d(c['updated_at']),
      ),
      data: TimetableData(
        semester: json['semester'] is Map
            ? _readSemester(
                (json['semester']! as Map<Object?, Object?>).map(
                  (Object? k, Object? v) => MapEntry<String, dynamic>(_s(k), v),
                ),
              )
            : null,
        holidays: _list(json['holidays']).map(_readHoliday).toList(growable: false),
        periods: _list(json['periods']).map(_readPeriod).toList(growable: false),
        bellPeriods: _list(json['bell_periods']).map(_readBell).toList(growable: false),
        lessons: _list(json['lessons']).map(_readLesson).toList(growable: false),
        changes: _list(json['changes']).map(_readChange).toList(growable: false),
        announcements: _list(
          json['announcements'],
        ).map(_readAnnouncement).toList(growable: false),
      ),
      updates: _list(json['updates']).map(_readUpdate).toList(growable: false),
    );
  }

  static Semester _readSemester(Map<String, dynamic> j) => Semester(
    id: _s(j['id']),
    name: _s(j['name']),
    startDate: _dateOnly(j['start_date']),
    endDate: _dateOnly(j['end_date']),
    week1IsOdd: j['week1_is_odd'] != false,
    isCurrent: j['is_current'] == true,
  );

  static Holiday _readHoliday(Map<String, dynamic> j) => Holiday(
    id: _s(j['id']),
    semesterId: _sn(j['semester_id']),
    name: _s(j['name']),
    startDate: _dateOnly(j['start_date']),
    endDate: _dateOnly(j['end_date']),
  );

  static AcademicPeriod _readPeriod(Map<String, dynamic> j) => AcademicPeriod(
    id: _s(j['id']),
    semesterId: _sn(j['semester_id']),
    kind: PeriodKind.parse(_sn(j['kind'])),
    name: _s(j['name']),
    startDate: _dateOnly(j['start_date']),
    endDate: _dateOnly(j['end_date']),
  );

  static BellPeriod _readBell(Map<String, dynamic> j) =>
      BellPeriod(number: _i(j['number']), start: _t(j['start']), end: _t(j['end']));

  static Lesson _readLesson(Map<String, dynamic> j) => Lesson(
    id: _s(j['id']),
    courseId: _s(j['course_id']),
    weekday: _i(j['weekday'], 1),
    start: _t(j['start']),
    end: _t(j['end']),
    subject: _s(j['subject']),
    type: LessonType.parse(_sn(j['type'])),
    room: _sn(j['room']),
    building: _sn(j['building']),
    teacher: _sn(j['teacher']),
    week: WeekParity.tryParse(_sn(j['week'])) ?? WeekParity.all,
    subgroup: _i(j['subgroup']),
    notes: _sn(j['notes']),
  );

  static LessonChange _readChange(Map<String, dynamic> j) => LessonChange(
    id: _s(j['id']),
    courseId: _s(j['course_id']),
    date: _dateOnly(j['date']),
    kind: switch (_s(j['kind'])) {
      'cancelled' => ChangeKind.cancelled,
      'extra' => ChangeKind.extra,
      _ => ChangeKind.modified,
    },
    lessonId: _sn(j['lesson_id']),
    newStart: j['new_start'] == null ? null : _t(j['new_start']),
    newEnd: j['new_end'] == null ? null : _t(j['new_end']),
    newSubject: _sn(j['new_subject']),
    newType: j['new_type'] == null ? null : LessonType.parse(_s(j['new_type'])),
    newRoom: _sn(j['new_room']),
    newBuilding: _sn(j['new_building']),
    newTeacher: _sn(j['new_teacher']),
    subgroup: _i(j['subgroup']),
    note: _sn(j['note']),
    createdAt: _d(j['created_at']),
  );

  static Announcement _readAnnouncement(Map<String, dynamic> j) => Announcement(
    id: _s(j['id']),
    title: _s(j['title']),
    body: _s(j['body']),
    courseIds: j['course_ids'] is List
        ? (j['course_ids']! as List<Object?>).map(_s).toList(growable: false)
        : null,
    createdAt: _d(j['created_at']),
  );

  static UpdateItem _readUpdate(Map<String, dynamic> j) => UpdateItem(
    id: _s(j['id']),
    kind: _s(j['kind']) == 'announcement'
        ? UpdateKind.announcement
        : UpdateKind.timetableChange,
    title: _s(j['title']),
    body: _s(j['body']),
    createdAt: _d(j['created_at']),
    date: j['date'] == null ? null : _dateOnly(j['date']),
    courseId: _sn(j['course_id']),
    unread: j['unread'] == true,
  );
}

/// What the cache holds for one course, and when it was last known to be true.
class CachedTimetable {
  const CachedTimetable({
    required this.course,
    required this.data,
    required this.updates,
    required this.syncedAt,
  });

  final Course course;
  final TimetableData data;
  final List<UpdateItem> updates;

  /// Drives the quiet "Offline · updated 2 h ago" line.
  final DateTime syncedAt;
}
