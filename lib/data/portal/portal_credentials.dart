import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/models.dart';

/// Where the portal session is kept between launches.
///
/// A token and — if the student asked to stay signed in — their password. Both
/// go in the Android keystore rather than in shared preferences: an app's
/// preferences are private to the app, but they are plain files that a rooted
/// phone or an ADB backup can read, and a university password is a password
/// wherever it is sitting.
///
/// Nothing here ever leaves the device, and "Sign out" deletes all of it.
abstract interface class PortalCredentials {
  Future<PortalSession?> read();
  Future<void> write(PortalSession session);

  /// Replaces just the token, after signing back in behind the scenes.
  Future<void> updateToken(String token);

  Future<void> clear();
}

/// What is stored: who, their bearer token, and optionally the password that
/// can get a new one.
class PortalSession {
  const PortalSession({
    required this.student,
    required this.token,
    this.password,
  });

  final StudentProfile student;
  final String token;

  /// Null when the student did not ask to stay signed in. The app then has to
  /// ask them again when the portal expires the token.
  final String? password;

  bool get canSignInAgain => password != null;

  PortalSession withToken(String next) =>
      PortalSession(student: student, token: next, password: password);
}

class KeystorePortalCredentials implements PortalCredentials {
  KeystorePortalCredentials([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'unify.portal.token';
  static const String _passwordKey = 'unify.portal.password';
  static const String _usernameKey = 'unify.portal.username';
  static const String _nameKey = 'unify.portal.name';
  static const String _groupKey = 'unify.portal.group';
  static const String _programmeKey = 'unify.portal.programme';
  static const String _studentIdKey = 'unify.portal.student_id';

  @override
  Future<PortalSession?> read() async {
    try {
      final String? token = await _storage.read(key: _tokenKey);
      final String? username = await _storage.read(key: _usernameKey);
      if (token == null || username == null) {
        return null;
      }
      return PortalSession(
        student: StudentProfile(
          username: username,
          name: await _storage.read(key: _nameKey),
          group: await _storage.read(key: _groupKey),
          programme: await _storage.read(key: _programmeKey),
          studentId: await _storage.read(key: _studentIdKey),
        ),
        token: token,
        password: await _storage.read(key: _passwordKey),
      );
    } on Object {
      // A keystore that cannot be opened — a phone restored from a backup on
      // another device, usually — reads as "nobody is signed in", which sends
      // the student to the sign-in screen rather than to a crash.
      return null;
    }
  }

  @override
  Future<void> write(PortalSession session) async {
    final StudentProfile student = session.student;
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(key: _usernameKey, value: student.username);
    await _write(_nameKey, student.name);
    await _write(_groupKey, student.group);
    await _write(_programmeKey, student.programme);
    await _write(_studentIdKey, student.studentId);
    await _write(_passwordKey, session.password);
  }

  @override
  Future<void> updateToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clear() => _storage.deleteAll();

  /// Writing null leaves the old value behind, which is how a student who
  /// turned "stay signed in" off would have kept their password stored.
  Future<void> _write(String key, String? value) =>
      value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value);
}

/// Keeps the session in memory only. Demo mode and tests.
class InMemoryPortalCredentials implements PortalCredentials {
  InMemoryPortalCredentials([this._session]);

  PortalSession? _session;

  @override
  Future<PortalSession?> read() async => _session;

  @override
  Future<void> write(PortalSession session) async => _session = session;

  @override
  Future<void> updateToken(String token) async =>
      _session = _session?.withToken(token);

  @override
  Future<void> clear() async => _session = null;
}
