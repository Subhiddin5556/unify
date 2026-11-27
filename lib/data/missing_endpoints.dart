import 'package:shared_preferences/shared_preferences.dart';

import '../app/config.dart';
import 'sync_policy.dart';

/// Remembers which portal calls answered "there is no such thing here".
///
/// Two of the five calls the app knows about — `grades/` and `updates/` — do
/// not exist on the portal yet. Both were asked for on every
/// launch, which means every student in the university sent two requests a day
/// for nothing and the portal answered them: the screens already say "Not
/// available yet", so the reply changed nothing on either side.
///
/// A 404 is now remembered and the call is skipped until
/// [SyncPolicy.probeMissingEvery] has passed. The endpoints still arrive the
/// day the portal team ships them — no app update, no flag — but at one probe
/// a day rather than one per launch.
///
/// A path is forgotten the moment it answers with anything else, so a call
/// that comes back from a deploy is not held out for a day.
///
/// **And the memory does not survive an app update.** This cost a release:
/// `grades/` 404'd for months, every phone wrote that down, and the build
/// that finally added the Grades screen inherited the note and never sent a
/// single request. Internet fine, portal fine, endpoint live, and the app
/// quietly refusing to ask because an older version of itself had concluded
/// there was nothing there. A new build is exactly the moment "this does not
/// exist" stops being trustworthy, so each one re-probes everything once.
abstract interface class MissingEndpoints {
  /// Whether [path] is worth asking for at [now].
  Future<bool> worthAsking(String path, DateTime now);

  /// The portal said 404. Remembered, with when.
  Future<void> remember(String path, DateTime at);

  /// It answered. Forgotten, so the next call goes straight out.
  Future<void> forget(String path);
}

class StoredMissingEndpoints implements MissingEndpoints {
  StoredMissingEndpoints(this._prefs);

  final SharedPreferencesAsync _prefs;

  static String _keyFor(String path) => 'unify.portal.missing.$path';

  /// The build that wrote the note, stored beside it.
  static String _buildKeyFor(String path) => 'unify.portal.missing.$path.build';

  @override
  Future<bool> worthAsking(String path, DateTime now) async {
    try {
      final String? at = await _prefs.getString(_keyFor(path));
      if (at == null) {
        return true;
      }
      // Written by a different build, or by one too old to say which. The
      // app has changed since; what it knows about this path has not been
      // true since the moment it was installed.
      final String? build = await _prefs.getString(_buildKeyFor(path));
      if (build != UnifyConfig.buildNumber) {
        return true;
      }
      final DateTime? since = DateTime.tryParse(at);
      if (since == null) {
        return true;
      }
      return now.difference(since).abs() >= SyncPolicy.probeMissingEvery;
    } on Object {
      // Preferences that cannot be read must never be the reason a call is not
      // made: not knowing costs one request, and guessing wrong costs a
      // feature.
      return true;
    }
  }

  @override
  Future<void> remember(String path, DateTime at) async {
    try {
      await _prefs.setString(_keyFor(path), at.toIso8601String());
      await _prefs.setString(_buildKeyFor(path), UnifyConfig.buildNumber);
    } on Object {
      // See above. The call is simply made again next time.
    }
  }

  @override
  Future<void> forget(String path) async {
    try {
      await _prefs.remove(_keyFor(path));
      await _prefs.remove(_buildKeyFor(path));
    } on Object {
      // Nothing depends on this succeeding.
    }
  }
}

/// Remembers for this launch only. Tests, and any build with no preferences
/// behind it.
class InMemoryMissingEndpoints implements MissingEndpoints {
  final Map<String, DateTime> _seen = <String, DateTime>{};

  @override
  Future<bool> worthAsking(String path, DateTime now) async {
    final DateTime? since = _seen[path];
    return since == null ||
        now.difference(since).abs() >= SyncPolicy.probeMissingEvery;
  }

  @override
  Future<void> remember(String path, DateTime at) async => _seen[path] = at;

  @override
  Future<void> forget(String path) async => _seen.remove(path);
}
