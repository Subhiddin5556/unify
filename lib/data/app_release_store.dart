import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_update.dart';

/// What the portal last said about the app, kept across launches.
///
/// Not in the timetable cache, and deliberately: that is keyed by student and
/// cleared on sign-out, and a floor under the *app* is neither one student's
/// business nor something signing out should lift.
///
/// The one rule worth stating: **what the portal last said replaces what it
/// said before, including when it says nothing.** Everywhere else in Unify a
/// figure the portal has published is kept until another one arrives — see the
/// absence limit — because forgetting it would show a student a worse number.
/// Here the opposite is true. A floor the portal can set and cannot lift is a
/// brick: the day they drop the field, every phone has to come back to life.
abstract interface class AppReleaseStore {
  Future<AppRelease> read();

  Future<void> write(AppRelease release);

  /// The newest version the student has been offered and waved away, so the
  /// card is a notice rather than a standing complaint.
  Future<String?> dismissed();

  Future<void> dismiss(String version);
}

class StoredAppReleaseStore implements AppReleaseStore {
  StoredAppReleaseStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const String _minimum = 'unify.release.minimum';
  static const String _latest = 'unify.release.latest';
  static const String _message = 'unify.release.message';
  static const String _android = 'unify.release.android';
  static const String _ios = 'unify.release.ios';
  static const String _dismissedKey = 'unify.release.dismissed';

  @override
  Future<AppRelease> read() async {
    try {
      return AppRelease(
        minimum: await _prefs.getString(_minimum),
        latest: await _prefs.getString(_latest),
        message: await _prefs.getString(_message),
        androidUrl: await _prefs.getString(_android),
        iosUrl: await _prefs.getString(_ios),
      );
    } on Object {
      // A store that will not open must never be the reason a student cannot
      // open their timetable. Nothing read is nothing published, which is the
      // state every build is in today anyway.
      return AppRelease.none;
    }
  }

  @override
  Future<void> write(AppRelease release) async {
    try {
      await _set(_minimum, release.minimum);
      await _set(_latest, release.latest);
      await _set(_message, release.message);
      await _set(_android, release.androidUrl);
      await _set(_ios, release.iosUrl);
    } on Object {
      // See read(). The next sync writes it again.
    }
  }

  Future<void> _set(String key, String? value) =>
      value == null ? _prefs.remove(key) : _prefs.setString(key, value);

  @override
  Future<String?> dismissed() async {
    try {
      return await _prefs.getString(_dismissedKey);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> dismiss(String version) async {
    try {
      await _prefs.setString(_dismissedKey, version);
    } on Object {
      // Costs one repeated card, once.
    }
  }
}

/// Keeps it in memory. The default inside [AppReleaseStore]'s only consumer,
/// so a test — or a repository built without one — behaves as a phone whose
/// portal has never published anything.
class InMemoryAppReleaseStore implements AppReleaseStore {
  AppRelease _release = AppRelease.none;
  String? _dismissed;

  @override
  Future<AppRelease> read() async => _release;

  @override
  Future<void> write(AppRelease release) async => _release = release;

  @override
  Future<String?> dismissed() async => _dismissed;

  @override
  Future<void> dismiss(String version) async => _dismissed = version;
}
