import 'dart:convert';

import 'package:hive_ce_flutter/hive_flutter.dart';

import '../repository.dart';
import 'timetable_codec.dart';

/// The offline cache.
///
/// `docs/architecture.md` is offline-first: render from here immediately, then sync behind
/// it. One JSON payload per student — the data is small and always read whole,
/// so a relational store would be machinery for its own sake.
///
/// Keyed by portal username, so two students who share a phone do not read
/// each other's timetable, and signing out and back in as someone else shows
/// their semester and not the last one's.
abstract interface class TimetableCache {
  Future<StudentSnapshot?> read(String username);

  /// The most recently synced student on this device.
  ///
  /// For the background task, which runs in its own isolate with no session to
  /// read: it re-plans reminders from whatever was last synced, and asking the
  /// cache who that was costs nothing and keeps the keystore out of a
  /// background isolate.
  Future<StudentSnapshot?> readLatest();

  Future<void> write(StudentSnapshot snapshot);

  Future<void> clear(String username);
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
  Future<StudentSnapshot?> read(String username) async {
    final String? raw = _box.get(username);
    if (raw == null) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        return null;
      }
      final StudentSnapshot? snapshot = TimetableCodec.decode(decoded);
      if (snapshot == null) {
        // Written by an older version of the app, in a shape this one has no
        // way to read. Dropped rather than guessed at; the next sync refills
        // it.
        await _box.delete(username);
      }
      return snapshot;
    } on Object {
      // A half-written or corrupt payload is not worth recovering, and a cache
      // must never be the reason an app cannot start.
      await _box.delete(username);
      return null;
    }
  }

  @override
  Future<StudentSnapshot?> readLatest() async {
    StudentSnapshot? latest;
    for (final String key in _box.keys.cast<String>()) {
      final StudentSnapshot? snapshot = await read(key);
      if (snapshot == null) {
        continue;
      }
      if (latest == null || snapshot.syncedAt.isAfter(latest.syncedAt)) {
        latest = snapshot;
      }
    }
    return latest;
  }

  @override
  Future<void> write(StudentSnapshot snapshot) => _box.put(
    snapshot.student.username,
    jsonEncode(TimetableCodec.encode(snapshot)),
  );

  @override
  Future<void> clear(String username) => _box.delete(username);
}

/// Keeps the cache in memory. Tests only — a real device has a Hive box, and
/// "offline" means nothing without one.
class InMemoryTimetableCache implements TimetableCache {
  final Map<String, StudentSnapshot> _entries = <String, StudentSnapshot>{};

  @override
  Future<StudentSnapshot?> read(String username) async => _entries[username];

  @override
  Future<StudentSnapshot?> readLatest() async =>
      _entries.values.isEmpty ? null : _entries.values.last;

  @override
  Future<void> write(StudentSnapshot snapshot) async =>
      _entries[snapshot.student.username] = snapshot;

  @override
  Future<void> clear(String username) async => _entries.remove(username);
}
