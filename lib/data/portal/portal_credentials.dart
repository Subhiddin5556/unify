import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/models.dart';

/// Where the portal session is kept between launches.
///
/// The bearer token and the few facts the portal told us about the student —
/// and **never the password**. A password the app does not keep cannot be read
/// off a rooted phone, pulled out of a backup or leaked by this code, and the
/// price is that an expired token sends the student back to the sign-in screen
/// instead of being refreshed behind them.
///
/// It goes in the Android keystore rather than in shared preferences: an app's
/// preferences are private to the app, but they are plain files that a rooted
/// phone or an ADB backup can read.
///
/// Nothing here ever leaves the device, and "Sign out" deletes all of it.
abstract interface class PortalCredentials {
  Future<PortalSession?> read();
  Future<void> write(PortalSession session);
  Future<void> clear();
}

/// What is stored: who, and their bearer token.
class PortalSession {
  const PortalSession({required this.student, required this.token});

  final StudentProfile student;
  final String token;
}

class KeystorePortalCredentials implements PortalCredentials {
  KeystorePortalCredentials([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'unify.portal.token';
  static const String _usernameKey = 'unify.portal.username';
  static const String _nameKey = 'unify.portal.name';
  static const String _groupKey = 'unify.portal.group';
  static const String _programmeKey = 'unify.portal.programme';
  static const String _yearKey = 'unify.portal.year';
  static const String _specialityCodeKey = 'unify.portal.speciality_code';
  static const String _activeKey = 'unify.portal.is_active';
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
          year: await _storage.read(key: _yearKey),
          specialityCode: await _storage.read(key: _specialityCodeKey),
          isActive: switch (await _storage.read(key: _activeKey)) {
            'true' => true,
            'false' => false,
            _ => null,
          },
          studentId: await _storage.read(key: _studentIdKey),
        ),
        token: token,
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
    await _write(_yearKey, student.year);
    await _write(_specialityCodeKey, student.specialityCode);
    await _write(_activeKey, student.isActive?.toString());
    await _write(_studentIdKey, student.studentId);
  }

  @override
  Future<void> clear() => _storage.deleteAll();

  /// Writing null leaves the old value behind, so a field the portal has
  /// stopped sending is deleted rather than kept from last time.
  Future<void> _write(String key, String? value) =>
      value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value);
}

/// Keeps the session in memory only, so a test never writes to the keystore.
class InMemoryPortalCredentials implements PortalCredentials {
  InMemoryPortalCredentials([this._session]);

  PortalSession? _session;

  @override
  Future<PortalSession?> read() async => _session;

  @override
  Future<void> write(PortalSession session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}
