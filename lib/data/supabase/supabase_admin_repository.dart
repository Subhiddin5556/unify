import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../admin_repository.dart';
import 'mappers.dart';

/// The admin panel, against a real Supabase project.
///
/// Every method here is a call to one of the security-definer RPCs in
/// `supabase/migrations/`. None of them writes a table directly, because none of
/// them is allowed to: readme §11 grants no insert, update or delete to anyone,
/// so the RPC is the only door — and it is the door that validates input and
/// saves a version in the same transaction.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  Map<String, dynamic> _row(Object? value) =>
      (value! as Map<Object?, Object?>).map(
        (Object? k, Object? v) => MapEntry<String, dynamic>(k.toString(), v),
      );

  List<Map<String, dynamic>> _rows(Object? value) => value is List
      ? value
            .whereType<Map<Object?, Object?>>()
            .map(_row)
            .toList(growable: false)
      : const <Map<String, dynamic>>[];

  @override
  Future<AdminStats> stats() async {
    final Object? result = await _client.rpc<Object?>('admin_stats');
    if (result is! Map) {
      return const AdminStats();
    }
    final Map<String, dynamic> json = _row(result);
    final Object? last = json['last_published'];
    return AdminStats(
      courseCount: json['course_count'] as int? ?? 0,
      activeStudents: json['active_students'] as int? ?? 0,
      lastPublishedAt: last == null
          ? null
          : DateTime.tryParse('$last')?.toLocal(),
    );
  }

  @override
  Future<List<Course>> courses() async {
    // Not a table read: join codes are not granted to anyone, so this RPC is
    // the only path by which one leaves the database.
    final Object? result = await _client.rpc<Object?>('admin_courses');
    return _rows(result).map(Rows.course).toList(growable: false);
  }

  @override
  Future<Course> createCourse({
    required String shortName,
    required String title,
    bool hasSubgroups = false,
    String? joinCode,
  }) async {
    final Object? result = await _client.rpc<Object?>(
      'create_course',
      params: <String, dynamic>{
        'p_short_name': shortName,
        'p_title': title,
        'p_has_subgroups': hasSubgroups,
        'p_join_code': joinCode,
      },
    );
    return Rows.course(_row(result));
  }

  @override
  Future<String> regenerateJoinCode(String courseId) async {
    final Object? result = await _client.rpc<Object?>(
      'regenerate_join_code',
      params: <String, dynamic>{'p_course_id': courseId},
    );
    return result?.toString() ?? '';
  }

  @override
  Future<void> archiveCourse(String courseId, {required bool archived}) =>
      _client.rpc<void>(
        'archive_course',
        params: <String, dynamic>{
          'p_course_id': courseId,
          'p_archived': archived,
        },
      );

  @override
  Future<TimetableData> timetableFor(String courseId) async {
    final List<List<Map<String, dynamic>>> results =
        await Future.wait<List<Map<String, dynamic>>>(
          <Future<List<Map<String, dynamic>>>>[
            _client.from('semesters').select().eq('is_current', true).limit(1),
            _client.from('holidays').select(),
            _client.from('bell_periods').select().order('number'),
            _client.from('lessons').select().eq('course_id', courseId),
            _client.from('lesson_changes').select().eq('course_id', courseId),
          ],
        );

    return TimetableData(
      semester: results[0].isEmpty ? null : Rows.semester(results[0].first),
      holidays: results[1].map(Rows.holiday).toList(growable: false),
      bellPeriods: results[2].map(Rows.bellPeriod).toList(growable: false),
      lessons: results[3].map(Rows.lesson).toList(growable: false),
      changes: results[4].map(Rows.change).toList(growable: false),
    );
  }

  /// The shape `upsert_lesson` and `publish_timetable` expect.
  Map<String, dynamic> _lessonJson(Lesson lesson) => <String, dynamic>{
    if (lesson.id.isNotEmpty && !lesson.id.startsWith('import-'))
      'id': lesson.id,
    'course_id': lesson.courseId,
    'weekday': lesson.weekday,
    'start_time': lesson.start.format(),
    'end_time': lesson.end.format(),
    'subject': lesson.subject,
    'type': lesson.type.name,
    'room': lesson.room,
    'building': lesson.building,
    'teacher': lesson.teacher,
    'week': lesson.week.name,
    'subgroup': lesson.subgroup,
    'notes': lesson.notes,
  };

  @override
  Future<void> upsertLesson(Lesson lesson) => _client.rpc<void>(
    'upsert_lesson',
    params: <String, dynamic>{'p_lesson': _lessonJson(lesson)},
  );

  @override
  Future<void> deleteLesson(String lessonId) => _client.rpc<void>(
    'delete_lesson',
    params: <String, dynamic>{'p_lesson_id': lessonId},
  );

  @override
  Future<void> upsertChange(LessonChange change) async {
    await _client.rpc<void>(
      'upsert_change',
      params: <String, dynamic>{
        'p_change': <String, dynamic>{
          if (change.id.isNotEmpty) 'id': change.id,
          'course_id': change.courseId,
          'date': _dateOnly(change.date),
          'lesson_id': change.lessonId,
          'kind': change.kind.name,
          'new_start_time': change.newStart?.format(),
          'new_end_time': change.newEnd?.format(),
          'new_subject': change.newSubject,
          'new_type': change.newType?.name,
          'new_room': change.newRoom,
          'new_building': change.newBuilding,
          'new_teacher': change.newTeacher,
          'subgroup': change.subgroup,
          'note': change.note,
        },
      },
    );
    // A one-day change is the urgent case: it goes live and goes out at once.
    await _notify(
      type: 'change',
      courseIds: <String>[change.courseId],
      title: _changeTitle(change),
      body: change.note ?? '',
      date: change.date,
    );
  }

  /// A one-line summary of what moved, for the push itself.
  String _changeTitle(LessonChange change) => switch (change.kind) {
    ChangeKind.cancelled => 'A class was cancelled',
    ChangeKind.extra => 'An extra class was added',
    ChangeKind.modified => 'A class was changed',
  };

  @override
  Future<void> deleteChange(String changeId) => _client.rpc<void>(
    'delete_change',
    params: <String, dynamic>{'p_change_id': changeId},
  );

  @override
  Future<String> publishTimetable({
    required List<String> courseIds,
    required List<Lesson> lessons,
    String? summary,
    bool notify = true,
  }) async {
    final Object? result = await _client.rpc<Object?>(
      'publish_timetable',
      params: <String, dynamic>{
        'p_course_ids': courseIds,
        'p_lessons': lessons.map(_lessonJson).toList(growable: false),
        'p_summary': summary,
      },
    );
    if (notify) {
      await _notify(
        type: 'timetable',
        courseIds: courseIds,
        title: 'Your timetable was updated',
        body: summary ?? 'Open Unify to see what changed.',
      );
    }
    return result?.toString() ?? '';
  }

  /// Asks the `notify` Edge Function to push.
  ///
  /// Deliberately never rethrows: the write it follows has already been
  /// committed, and losing a push is not worth telling the admin their publish
  /// failed when it did not. The function itself refuses anyone who is not an
  /// admin, and it is the only place a service account exists.
  Future<void> _notify({
    required String type,
    required String title,
    required String body,
    List<String>? courseIds,
    DateTime? date,
  }) async {
    try {
      await _client.functions.invoke(
        'notify',
        body: <String, dynamic>{
          'type': type,
          'courseIds': courseIds,
          'title': title,
          'body': body,
          if (date != null) 'date': _dateOnly(date),
        },
      );
    } on Object {
      // Push is best-effort. The timetable is saved either way, and the app
      // picks the change up on its next sync.
    }
  }

  @override
  Future<List<TimetableVersion>> versions() async {
    final List<Map<String, dynamic>> rows = await _client
        .from('timetable_versions')
        .select('id, created_at, summary, course_ids')
        .order('created_at', ascending: false)
        .limit(50);

    return rows
        .map(
          (Map<String, dynamic> r) => TimetableVersion(
            id: '${r['id']}',
            createdAt:
                DateTime.tryParse('${r['created_at']}')?.toLocal() ??
                DateTime(1970),
            summary: '${r['summary']}',
            courseIds: r['course_ids'] is List
                ? (r['course_ids']! as List<Object?>)
                      .map((Object? v) => '$v')
                      .toList(growable: false)
                : const <String>[],
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> restoreVersion(String versionId) => _client.rpc<void>(
    'restore_version',
    params: <String, dynamic>{'p_version_id': versionId},
  );

  @override
  Future<List<Announcement>> announcements() async {
    final List<Map<String, dynamic>> rows = await _client
        .from('announcements')
        .select()
        .order('created_at', ascending: false);
    return rows.map(Rows.announcement).toList(growable: false);
  }

  @override
  Future<void> updateAnnouncement({
    required String id,
    required String title,
    required String body,
    List<String>? courseIds,
  }) async {
    await _client.rpc<void>(
      'update_announcement',
      params: <String, dynamic>{
        'p_id': id,
        'p_title': title,
        'p_body': body,
        'p_course_ids': courseIds,
      },
    );
  }

  @override
  Future<void> deleteAnnouncement(String id) async {
    await _client.rpc<void>(
      'delete_announcement',
      params: <String, dynamic>{'p_id': id},
    );
  }

  @override
  Future<void> createAnnouncement({
    required String title,
    required String body,
    List<String>? courseIds,
  }) async {
    await _client.rpc<void>(
      'create_announcement',
      params: <String, dynamic>{
        'p_title': title,
        'p_body': body,
        'p_course_ids': courseIds,
      },
    );
    // Readme §6.3: sending an announcement pushes it and adds it to Updates.
    await _notify(
      type: 'announcement',
      courseIds: courseIds,
      title: title,
      body: body,
    );
  }

  @override
  Future<Semester?> currentSemester() async {
    final List<Map<String, dynamic>> rows = await _client
        .from('semesters')
        .select()
        .eq('is_current', true)
        .limit(1);
    return rows.isEmpty ? null : Rows.semester(rows.first);
  }

  @override
  Future<void> upsertSemester(Semester semester) => _client.rpc<void>(
    'upsert_semester',
    params: <String, dynamic>{
      'p_semester': <String, dynamic>{
        if (semester.id.isNotEmpty) 'id': semester.id,
        'name': semester.name,
        'start_date': _dateOnly(semester.startDate),
        'end_date': _dateOnly(semester.endDate),
        'week1_is_odd': semester.week1IsOdd,
        'is_current': semester.isCurrent,
      },
    },
  );

  @override
  Future<List<Holiday>> holidays() async {
    final List<Map<String, dynamic>> rows = await _client
        .from('holidays')
        .select()
        .order('start_date');
    return rows.map(Rows.holiday).toList(growable: false);
  }

  @override
  Future<void> upsertHoliday(Holiday holiday) => _client.rpc<void>(
    'upsert_holiday',
    params: <String, dynamic>{
      'p_holiday': <String, dynamic>{
        if (holiday.id.isNotEmpty) 'id': holiday.id,
        'semester_id': holiday.semesterId,
        'name': holiday.name,
        'start_date': _dateOnly(holiday.startDate),
        'end_date': _dateOnly(holiday.endDate),
      },
    },
  );

  @override
  Future<void> deleteHoliday(String holidayId) => _client.rpc<void>(
    'delete_holiday',
    params: <String, dynamic>{'p_holiday_id': holidayId},
  );

  @override
  Future<List<BellPeriod>> bellPeriods() async {
    final List<Map<String, dynamic>> rows = await _client
        .from('bell_periods')
        .select()
        .order('number');
    return rows.map(Rows.bellPeriod).toList(growable: false);
  }

  @override
  Future<void> setBellPeriods(List<BellPeriod> periods) => _client.rpc<void>(
    'set_bell_periods',
    params: <String, dynamic>{
      'p_periods': periods
          .map(
            (BellPeriod p) => <String, dynamic>{
              'number': p.number,
              'start_time': p.start.format(),
              'end_time': p.end.format(),
            },
          )
          .toList(growable: false),
    },
  );

  @override
  Future<void> setAdminCode(String code) => _client.rpc<void>(
    'set_admin_code',
    params: <String, dynamic>{'new_code': code},
  );

  @override
  Future<String?> readSetting(String key) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('app_settings')
        .select('value')
        .eq('key', key)
        .limit(1);
    if (rows.isEmpty) {
      return null;
    }
    final Object? value = rows.first['value'];
    return value is String ? value : value?.toString();
  }

  @override
  Future<void> writeSetting(String key, String value) => _client.rpc<void>(
    'set_app_setting',
    params: <String, dynamic>{'p_key': key, 'p_value': value},
  );
}

/// Postgres `date` wants `2026-10-05`, not an ISO timestamp.
String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
