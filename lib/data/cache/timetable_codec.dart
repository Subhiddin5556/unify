import 'package:collection/collection.dart';

import '../../domain/exam_periods.dart';
import '../../domain/models.dart';
import '../../domain/schedule_diff.dart';
import '../../domain/timetable_data.dart';
import '../repository.dart';

/// JSON for the offline cache.
///
/// Serialisation lives in the data layer on purpose: `lib/domain/` stays plain
/// Dart with no notion of storage. The shapes here are the app's own, not the
/// portal's — a field rename upstream is a mapper change in `portal_parse.dart`
/// and not a cache migration.
abstract final class TimetableCodec {
  /// Bump when a shape here changes. A cache written by an older version is
  /// thrown away and re-synced rather than guessed at.
  ///
  /// 3: the semester arrives from the portal already dated, with the register
  /// attached and the marks beside it. Nothing written by versions 1 and 2 —
  /// weekly lessons, parity, subgroups, admin overrides, announcements — has
  /// anywhere to go in this shape, so those entries are dropped.
  static const int version = 3;

  static Map<String, Object?> encode(StudentSnapshot snapshot) =>
      <String, Object?>{
        'version': version,
        'synced_at': snapshot.syncedAt.toIso8601String(),
        // Absent from a cache written before `GET profile/` existed, which
        // reads as "never asked" and costs one extra call on the next sync.
        'details_at': snapshot.detailsAt?.toIso8601String(),
        'student': _student(snapshot.student),
        'semester': snapshot.data.semester == null
            ? null
            : _semester(snapshot.data.semester!),
        'lessons': snapshot.data.dated.map(_lesson).toList(growable: false),
        'attendance': snapshot.data.attendance
            .map(_attendance)
            .toList(growable: false),
        'absence_hours': snapshot.data.absenceHours,
        'absence_limit': snapshot.data.absenceLimit,
        'changes': snapshot.changes.map(_change).toList(growable: false),
      };

  static StudentSnapshot? decode(Map<String, Object?> json) {
    if (json['version'] != version) {
      return null;
    }
    final DateTime? syncedAt = DateTime.tryParse(
      json['synced_at']?.toString() ?? '',
    );
    final Object? student = json['student'];
    if (syncedAt == null || student is! Map<String, Object?>) {
      return null;
    }

    final List<DatedLesson> lessons = <DatedLesson>[
      for (final Object? row in _rows(json['lessons'])) _readLesson(row),
    ];
    final Object? semester = json['semester'];

    return StudentSnapshot(
      student: _readStudent(student),
      syncedAt: syncedAt,
      detailsAt: DateTime.tryParse(json['details_at']?.toString() ?? ''),
      data: TimetableData(
        semester: semester is Map<String, Object?>
            ? _readSemester(semester)
            : null,
        dated: List<DatedLesson>.unmodifiable(lessons),
        periods: examPeriods(lessons),
        attendance: List<CourseAttendance>.unmodifiable(<CourseAttendance>[
          for (final Object? row in _rows(json['attendance']))
            _readAttendance(row),
        ]),
        absenceHours: json['absence_hours'] is num
            ? (json['absence_hours']! as num).round()
            : null,
        absenceLimit: json['absence_limit'] is num
            ? (json['absence_limit']! as num).round()
            : null,
      ),
      changes: List<ScheduleChange>.unmodifiable(<ScheduleChange>[
        for (final Object? row in _rows(json['changes']))
          if (_readChange(row) case final ScheduleChange change) change,
      ]),
    );
  }

  // --- write ---------------------------------------------------------------

  static Map<String, Object?> _student(StudentProfile s) => <String, Object?>{
    'username': s.username,
    'name': s.name,
    'group': s.group,
    'programme': s.programme,
    'speciality_code': s.specialityCode,
    'year': s.year,
    'student_id': s.studentId,
  };

  static Map<String, Object?> _semester(Semester s) => <String, Object?>{
    'id': s.id,
    'name': s.name,
    'start_date': s.startDate.toIso8601String(),
    'end_date': s.endDate.toIso8601String(),
  };

  static Map<String, Object?> _lesson(DatedLesson l) => <String, Object?>{
    'date': l.date.toIso8601String(),
    'start': l.start.format(),
    'end': l.end.format(),
    'subject': l.subject,
    'code': l.courseCode,
    'type': l.type.name,
    'type_label': l.typeLabel,
    'room': l.room,
    'teacher': l.teacher,
    'shared': l.isShared,
    'recitation': l.isRecitation,
    'status': l.attendance?.status.name,
    'note': l.attendance?.note,
    'cancelled': l.isCancelled,
    'new': l.isNew,
    'previous_room': l.previousRoom,
    'previous_start': l.previousStart?.format(),
  };

  static Map<String, Object?> _attendance(CourseAttendance a) =>
      <String, Object?>{
        'code': a.courseCode,
        'name': a.courseName,
        'from_portal': a.fromPortal,
        'present': a.present,
        'absent': a.absent,
        'late': a.late,
        'excused': a.excused,
        'not_marked': a.notMarked,
        'total': a.total,
      };

  static Map<String, Object?> _change(ScheduleChange c) => <String, Object?>{
    'kind': c.kind.name,
    'lesson': _lesson(c.lesson),
    // The day it was published. No version bump for it: a cache written
    // before this reads as null, which is the one change `changesWorthKeeping`
    // never ages out, and the next sync stamps everything it finds.
    'published_on': c.publishedOn?.toIso8601String(),
  };

  // --- read ----------------------------------------------------------------

  static List<Object?> _rows(Object? raw) =>
      raw is List<Object?> ? raw : const <Object?>[];

  static Map<String, Object?> _map(Object? raw) =>
      raw is Map<String, Object?> ? raw : const <String, Object?>{};

  static String? _text(Object? raw) {
    final String text = (raw ?? '').toString();
    return text.isEmpty ? null : text;
  }

  static int _int(Object? raw) => raw is num ? raw.round() : 0;

  static StudentProfile _readStudent(Map<String, Object?> json) =>
      StudentProfile(
        username: json['username']?.toString() ?? '',
        name: _text(json['name']),
        group: _text(json['group']),
        programme: _text(json['programme']),
        specialityCode: _text(json['speciality_code']),
        year: _text(json['year']),
        studentId: _text(json['student_id']),
      );

  static Semester _readSemester(Map<String, Object?> json) => Semester(
    id: json['id']?.toString() ?? 'current',
    name: json['name']?.toString() ?? '',
    startDate: DateTime.parse(json['start_date']! as String),
    endDate: DateTime.parse(json['end_date']! as String),
  );

  static DatedLesson _readLesson(Object? raw) {
    final Map<String, Object?> json = _map(raw);
    final String? status = _text(json['status']);
    return DatedLesson(
      date: DateTime.parse(json['date']! as String),
      start: LocalTime.tryParse(json['start']?.toString() ?? '')!,
      end: LocalTime.tryParse(json['end']?.toString() ?? '')!,
      subject: json['subject']?.toString() ?? '',
      courseCode: _text(json['code']),
      type: LessonType.values.firstWhere(
        (LessonType t) => t.name == json['type'],
        orElse: () => LessonType.other,
      ),
      typeLabel: _text(json['type_label']),
      room: _text(json['room']),
      teacher: _text(json['teacher']),
      isShared: json['shared'] == true,
      isRecitation: json['recitation'] == true,
      attendance: status == null
          ? null
          : AttendanceMark(
              status: AttendanceStatus.parse(status),
              note: _text(json['note']),
            ),
      isCancelled: json['cancelled'] == true,
      isNew: json['new'] == true,
      previousRoom: _text(json['previous_room']),
      previousStart: LocalTime.tryParse(
        json['previous_start']?.toString() ?? '',
      ),
    );
  }

  static CourseAttendance _readAttendance(Object? raw) {
    final Map<String, Object?> json = _map(raw);
    return CourseAttendance(
      courseCode: _text(json['code']),
      courseName: json['name']?.toString() ?? '',
      present: _int(json['present']),
      absent: _int(json['absent']),
      late: _int(json['late']),
      excused: _int(json['excused']),
      notMarked: _int(json['not_marked']),
      total: _int(json['total']),
      // Absent from a cache written before the two were told apart. Read as
      // the portal's own, which is what every row in such a cache was treated
      // as; the next sync writes the truth.
      fromPortal: json['from_portal'] != false,
    );
  }

  static ScheduleChange? _readChange(Object? raw) {
    final Map<String, Object?> json = _map(raw);
    final ScheduleChangeKind? kind = ScheduleChangeKind.values.firstWhereOrNull(
      (ScheduleChangeKind k) => k.name == json['kind'],
    );
    if (kind == null || json['lesson'] == null) {
      return null;
    }
    return ScheduleChange(
      kind: kind,
      lesson: _readLesson(json['lesson']),
      publishedOn: DateTime.tryParse(json['published_on']?.toString() ?? ''),
    );
  }
}
