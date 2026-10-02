import 'dart:convert';

import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import 'timetable_codec.dart';

/// The offline cache.
///
/// Readme §10 is offline-first: render from here immediately, then sync behind
/// it. One JSON payload per course — the data is small and always read whole,
/// so a relational store would be machinery for its own sake.
abstract interface class TimetableCache {
  Future<CachedTimetable?> read(String courseId);

  Future<void> write({
    required Course course,
    required TimetableData data,
    required List<UpdateItem> updates,
    required DateTime syncedAt,
  });

  Future<void> clear(String courseId);
}

class HiveTimetableCache implements TimetableCache {
  HiveTimetableCache(this._box);

  final Box<String> _box;

  static const String boxName = 'unify_timetable_cache';

  /// Opens the box. Called once, during start-up.
  static Future<HiveTimetableCache> open() async {
    await Hive.initFlutter();
    final Box<String> box = await Hive.openBox<String>(boxName);
    return HiveTimetableCache(box);
  }

  @override
  Future<CachedTimetable?> read(String courseId) async {
    final String? raw = _box.get(courseId);
    if (raw == null) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return TimetableCodec.decode(decoded);
    } on FormatException {
      // A corrupt payload is not worth recovering; drop it and re-sync.
      await _box.delete(courseId);
      return null;
    }
  }

  @override
  Future<void> write({
    required Course course,
    required TimetableData data,
    required List<UpdateItem> updates,
    required DateTime syncedAt,
  }) => _box.put(
    course.id,
    jsonEncode(
      TimetableCodec.encode(
        course: course,
        data: data,
        updates: updates,
        syncedAt: syncedAt,
      ),
    ),
  );

  @override
  Future<void> clear(String courseId) => _box.delete(courseId);
}

/// Keeps the cache in memory. Used by tests and by demo mode, which has nothing
/// to be offline from.
class InMemoryTimetableCache implements TimetableCache {
  final Map<String, CachedTimetable> _entries = <String, CachedTimetable>{};

  @override
  Future<CachedTimetable?> read(String courseId) async => _entries[courseId];

  @override
  Future<void> write({
    required Course course,
    required TimetableData data,
    required List<UpdateItem> updates,
    required DateTime syncedAt,
  }) async {
    _entries[course.id] = CachedTimetable(
      course: course,
      data: data,
      updates: updates,
      syncedAt: syncedAt,
    );
  }

  @override
  Future<void> clear(String courseId) async => _entries.remove(courseId);
}
