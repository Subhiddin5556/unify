import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The last reply the portal gave for the mark book and the study plan.
///
/// **The portal's own JSON, kept verbatim.** Encoding the parsed model would
/// mean a second format to write, to test and to keep in step with the
/// portal; storing the reply means what comes back out is read by the same
/// parser that reads what comes back off the wire, and that parser is the
/// one with tests behind it.
///
/// Small enough for `SharedPreferences`: a semester of nine courses is about
/// seven kilobytes, and only the current one is kept.
///
/// Keyed by student code, because a shared phone must never show one
/// student the other's marks.
class MarksCache {
  /// [prefs] is optional and resolved **lazily**, which is not a style
  /// choice: `SharedPreferencesAsync()` throws in its own constructor when
  /// no platform is registered, and a repository is built in plenty of
  /// places that have not registered one — every unit test, for a start.
  /// Doing that work in a constructor took forty-three tests down with it.
  ///
  /// With no preferences to be had this degrades to a cache that stores
  /// nothing and returns nothing, which is exactly the behaviour the app
  /// had before there was a cache at all.
  MarksCache([SharedPreferencesAsync? prefs]) : _given = prefs;

  final SharedPreferencesAsync? _given;
  SharedPreferencesAsync? _resolved;
  bool _tried = false;

  SharedPreferencesAsync? get _prefs {
    if (_given != null) return _given;
    if (_tried) return _resolved;
    _tried = true;
    try {
      _resolved = SharedPreferencesAsync();
    } on Object {
      _resolved = null;
    }
    return _resolved;
  }

  static const String _gradesPrefix = 'unify.cache.grades.';
  static const String _planPrefix = 'unify.cache.plan.';
  static const String _atSuffix = '.at';

  Future<void> writeGrades(String username, Object? reply) =>
      _write(_gradesPrefix, username, reply);

  Future<void> writePlan(String username, Object? reply) =>
      _write(_planPrefix, username, reply);

  Future<CachedReply?> readGrades(String username) =>
      _read(_gradesPrefix, username);

  Future<CachedReply?> readPlan(String username) =>
      _read(_planPrefix, username);

  /// Everything kept for one student. Called on sign-out, with the rest.
  Future<void> clear(String username) async {
    final SharedPreferencesAsync? prefs = _prefs;
    if (prefs == null) return;
    for (final String prefix in <String>[_gradesPrefix, _planPrefix]) {
      try {
        await prefs.remove('$prefix$username');
        await prefs.remove('$prefix$username$_atSuffix');
      } on Object {
        // A cache that will not clear is not a reason to fail a sign-out.
        // The next student's marks are keyed under their own code anyway.
      }
    }
  }

  Future<void> _write(String prefix, String username, Object? reply) async {
    final SharedPreferencesAsync? prefs = _prefs;
    if (reply == null || prefs == null) return;
    try {
      await prefs.setString('$prefix$username', jsonEncode(reply));
      await prefs.setInt(
        '$prefix$username$_atSuffix',
        DateTime.now().millisecondsSinceEpoch,
      );
    } on Object {
      // Failing to cache costs an empty screen on the next flight. It must
      // never cost the fetch that just succeeded.
    }
  }

  Future<CachedReply?> _read(String prefix, String username) async {
    final SharedPreferencesAsync? prefs = _prefs;
    if (prefs == null) return null;
    try {
      final String? raw = await prefs.getString('$prefix$username');
      if (raw == null) return null;
      final int? at = await prefs.getInt('$prefix$username$_atSuffix');
      return (
        reply: jsonDecode(raw) as Object?,
        at: at == null ? null : DateTime.fromMillisecondsSinceEpoch(at),
      );
    } on Object {
      // Unreadable, or written by a version that stored something else.
      // Treated as nothing cached, which is the state the app already
      // handles.
      return null;
    }
  }
}

/// A reply out of the cache, and when it was put there.
typedef CachedReply = ({Object? reply, DateTime? at});
