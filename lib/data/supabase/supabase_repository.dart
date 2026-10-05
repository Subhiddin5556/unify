import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../cache/timetable_cache.dart';
import '../cache/timetable_codec.dart';
import '../demo/demo_repository.dart' show buildUpdates;
import '../repository.dart';
import 'mappers.dart';

/// Talks to Supabase, and falls back to the cache when it cannot.
///
/// Readme §10 is offline-first: a read returns fresh data when the network
/// allows and the cached copy when it does not, so a student on a basement
/// corridor still sees their timetable. Every successful read refreshes the
/// cache, so "last known good" is never far behind.
class SupabaseRepository implements UnifyRepository {
  // Positional, because Dart forbids a named parameter that starts with an
  // underscore, and these two fields are private.
  SupabaseRepository(this._client, this._cache, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SupabaseClient _client;
  final TimetableCache _cache;
  final DateTime Function() _now;

  DateTime? _lastSyncedAt;
  bool _offline = false;

  @override
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @override
  bool get isOffline => _offline;

  @override
  Future<RedeemResult> redeemCode(
    String code, {
    String? deviceHash,
    String? deviceModel,
  }) async {
    // Normalisation happens server-side too; this RPC is the only authority on
    // whether a code is right.
    final Object? response = await _client.rpc<Object?>(
      'redeem_code',
      params: <String, dynamic>{
        'code': code,
        'p_device_hash': deviceHash,
        'p_device_model': deviceModel,
      },
    );

    if (response is! Map) {
      return const CodeRejected();
    }
    final Map<String, dynamic> result = response.map(
      (Object? k, Object? v) => MapEntry<String, dynamic>(k.toString(), v),
    );

    switch (result['result']) {
      case 'course':
        final Object? course = result['course'];
        if (course is! Map) {
          return const CodeRejected();
        }
        return JoinedCourse(
          Rows.course(
            course.map(
              (Object? k, Object? v) => MapEntry<String, dynamic>(k.toString(), v),
            ),
          ),
        );
      case 'admin':
        return const UnlockedAdmin();
      case 'rate_limited':
        return const CodeRejected(rateLimited: true);
      default:
        return const CodeRejected();
    }
  }

  /// Exactly the columns `20261003000002_security.sql` grants to students.
  ///
  /// `join_code` is deliberately not among them — row-level security cannot
  /// hide a column, so a column grant does it instead. Asking for `*` therefore
  /// asks for a column the student may not read, and PostgREST refuses the
  /// whole request with 42501 rather than dropping the column. That is what it
  /// did: every student's app failed here, fell into the offline branch, found
  /// an empty cache on a fresh install, and rendered Today and Week with
  /// nothing in them while claiming to be offline. Admins never saw it because
  /// their panel reads courses through the admin_courses() RPC.
  static const String _courseColumns =
      'id, short_name, title, has_subgroups, archived, created_at, updated_at';

  @override
  Future<Course?> course(String courseId) async {
    try {
      final List<Map<String, dynamic>> rows = await _client
          .from('courses')
          .select(_courseColumns)
          .eq('id', courseId)
          .limit(1);
      _offline = false;
      if (rows.isEmpty) {
        return null;
      }
      return Rows.course(rows.first);
    } on Object {
      _offline = true;
      return (await _cache.read(courseId))?.course;
    }
  }

  @override
  Future<TimetableData> timetable(String courseId) async {
    try {
      final TimetableData data = await _fetchTimetable(courseId);
      _offline = false;
      _lastSyncedAt = _now();
      // A successful sync is the one honest signal that this device is still
      // in use. Not awaited: "students in the last 30 days" is not worth a
      // moment of a student's time.
      unawaited(touchMembership());
      // Refreshing the cache here, rather than in a separate sync step, means
      // "last known good" is whatever was last successfully rendered.
      final Course? fetched = await course(courseId);
      if (fetched != null) {
        await _cache.write(
          course: fetched,
          data: data,
          updates: _updatesFrom(data, courseId),
          syncedAt: _lastSyncedAt!,
        );
      }
      return data;
    } on Object {
      _offline = true;
      final CachedTimetable? cached = await _cache.read(courseId);
      if (cached == null) {
        return const TimetableData();
      }
      _lastSyncedAt = cached.syncedAt;
      return cached.data;
    }
  }

  @override
  Future<CachedTimetable?> cached(String courseId) => _cache.read(courseId);

  Future<TimetableData> _fetchTimetable(String courseId) async {
    // Seven small reads in parallel rather than one wide join: each is governed
    // by its own row-level security policy, and together they are one round
    // trip's worth of latency.
    final List<List<Map<String, dynamic>>> results =
        await Future.wait<List<Map<String, dynamic>>>(<Future<List<Map<String, dynamic>>>>[
          _client.from('semesters').select().eq('is_current', true).limit(1),
          _client.from('holidays').select(),
          _client.from('bell_periods').select().order('number'),
          _client.from('lessons').select().eq('course_id', courseId),
          _client.from('lesson_changes').select().eq('course_id', courseId),
          _client.from('announcements').select().order('created_at', ascending: false),
          _client.from('semester_periods').select().order('start_date'),
        ]);

    return TimetableData(
      semester: results[0].isEmpty ? null : Rows.semester(results[0].first),
      holidays: results[1].map(Rows.holiday).toList(growable: false),
      bellPeriods: results[2].map(Rows.bellPeriod).toList(growable: false),
      lessons: results[3].map(Rows.lesson).toList(growable: false),
      changes: results[4].map(Rows.change).toList(growable: false),
      announcements: results[5].map(Rows.announcement).toList(growable: false),
      periods: results[6].map(Rows.period).toList(growable: false),
    );
  }

  List<UpdateItem> _updatesFrom(TimetableData data, String courseId) =>
      buildUpdates(
        announcements: data.announcements,
        changes: data.changes,
        lessons: data.lessons,
      );

  @override
  Future<List<UpdateItem>> updates(String courseId) async {
    try {
      final TimetableData data = await _fetchTimetable(courseId);
      _offline = false;
      return _updatesFrom(data, courseId);
    } on Object {
      _offline = true;
      final CachedTimetable? cached = await _cache.read(courseId);
      return cached?.updates ?? const <UpdateItem>[];
    }
  }

  @override
  Future<bool?> isStillAdmin() async {
    try {
      final Object? result = await _client.rpc<Object?>('is_admin');
      return result is bool ? result : null;
    } on Object {
      // Offline, or the call failed. Unknown is not the same as no.
      return null;
    }
  }

  @override
  Future<void> giveUpAdmin() async {
    try {
      final String? userId = _client.auth.currentUser?.id;
      if (userId != null) {
        await _client.from('admins').delete().eq('user_id', userId);
      }
    } on Object {
      // Offline. The device leaves admin mode locally regardless; the row is
      // harmless on its own, since admin is never granted back from it.
    }
  }

  @override
  Future<void> touchMembership() async {
    try {
      await _client.rpc<void>('touch_membership');
    } on Object {
      // A missed heartbeat is not worth a visible failure.
    }
  }

  @override
  Future<void> leaveCourse(String courseId) async {
    await _cache.clear(courseId);
    try {
      final String? userId = _client.auth.currentUser?.id;
      if (userId != null) {
        await _client.from('memberships').delete().eq('user_id', userId);
      }
    } on Object {
      // Leaving is a local decision. If the row cannot be removed right now the
      // membership is orphaned server-side, which costs nothing and resolves
      // the next time the device joins anything.
    }
  }
}
