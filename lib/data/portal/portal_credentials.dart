import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/models.dart';

/// Where the portal session is kept between launches.
///
/// The bearer token, the few facts the portal told us about the student, and —
/// only while they leave "Stay signed in" on — the password that can get a
/// fresh token when the portal expires the one we have.
///
/// Keeping the password was reversed once and is now back, because the thing
/// it protected against never happened and the thing it caused did: the portal
/// expires tokens on its own schedule and has no refresh call, so an app with
/// nothing but a token sends the student back to the sign-in screen every few
/// days. That is what "the app isn't stable" meant.
///
/// It goes in the Android keystore rather than in shared preferences: an app's
/// preferences are private to the app, but they are plain files that a rooted
/// phone or an ADB backup can read. The keystore's own file is excluded from
/// Android's backup and device-transfer in `android/app/src/main/res/xml/`, so
/// the password cannot leave this phone even in a Google backup — and a
/// restored phone gets a clean sign-in rather than a blob it has no key for.
///
/// Nothing here ever leaves the device, and "Sign out" deletes all of it.
abstract interface class PortalCredentials {
  Future<PortalSession?> read();
  Future<void> write(PortalSession session);
  Future<void> clear();
}

/// What is stored: who, their bearer token, and the password behind it if they
/// asked to stay signed in.
class PortalSession {
  const PortalSession({
    required this.student,
    required this.token,
    this.password,
  });

  final StudentProfile student;
  final String token;

  /// Null when the student turned "Stay signed in" off. The app can then only
  /// use the token it has, and asks them again once the portal expires it.
  final String? password;

  /// Whether a dead token can be replaced without asking anyone.
  bool get canRenew => password != null;

  /// The same session with a fresh token, keeping the password.
  PortalSession renewed({
    required StudentProfile student,
    required String token,
  }) => PortalSession(student: student, token: token, password: password);

  /// The same session, with what the portal has since said about the student.
  PortalSession withStudent(StudentProfile student) =>
      PortalSession(student: student, token: token, password: password);
}

class KeystorePortalCredentials implements PortalCredentials {
  KeystorePortalCredentials([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  /// This launch's copy of the session, kept whether or not the store took it.
  ///
  /// A secure store can refuse. On iOS the Keychain answers `-34018`
  /// (`errSecMissingEntitlement`) for an app whose entitlements it does not
  /// like, and a throw from `write` used to come straight back out of
  /// `signIn` — past every `catch` in the repository, which only knows about
  /// portal failures — and leave the sign-in button spinning for ever.
  ///
  /// Worse than the spinner was the quiet version: a write that failed left
  /// nothing to read, so the first sync after a *successful* login found no
  /// session, ended it, and put the student back on the sign-in screen. The
  /// portal had accepted them. The phone had simply forgotten.
  ///
  /// With this, a store that will not keep anything costs a sign-in on the
  /// next launch and nothing today.
  PortalSession? _memory;

  static const String _tokenKey = 'unify.portal.token';
  static const String _passwordKey = 'unify.portal.password';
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
        // Nothing stored. Whatever this launch has signed in as still counts.
        return _memory;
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
        password: await _storage.read(key: _passwordKey),
      );
    } on Object {
      // A keystore that cannot be opened — a phone restored from a backup on
      // another device, usually — reads as "nobody is signed in", which sends
      // the student to the sign-in screen rather than to a crash. Unless they
      // have signed in since the app started, in which case that stands.
      return _memory;
    }
  }

  @override
  Future<void> write(PortalSession session) async {
    // Before the store, not after: this is the copy that keeps the app working
    // when the store refuses, and it must be in place even if the next line
    // throws.
    _memory = session;
    try {
      await _store(session);
    } on Object {
      // Said nowhere and shown nowhere: the student is signed in, and finding
      // out on the next launch that they have to type it again is a far
      // smaller thing than being told now that something went wrong.
    }
  }

  Future<void> _store(PortalSession session) async {
    final StudentProfile student = session.student;
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(key: _usernameKey, value: student.username);
    await _write(_passwordKey, session.password);
    await _write(_nameKey, student.name);
    await _write(_groupKey, student.group);
    await _write(_programmeKey, student.programme);
    await _write(_yearKey, student.year);
    await _write(_specialityCodeKey, student.specialityCode);
    await _write(_activeKey, student.isActive?.toString());
    await _write(_studentIdKey, student.studentId);
  }

  @override
  Future<void> clear() async {
    _memory = null;
    try {
      await _storage.deleteAll();
    } on Object {
      // Signing out has to work on a phone whose keystore does not.
    }
  }

  /// Writing null leaves the old value behind, so a field the portal has
  /// stopped sending is deleted rather than kept from last time — and turning
  /// "Stay signed in" off on the next sign-in deletes the password rather than
  /// leaving the old one in the keystore.
  Future<void> _write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: value);
}

/// Keeps the session in memory only, so a test never writes to the keystore.
class InMemoryPortalCredentials implements PortalCredentials {
  InMemoryPortalCredentials([this._session]);

  PortalSession? _session;

  /// How many times a session has been written. A renewal that forgets to
  /// store its new token looks identical from the outside until the next
  /// launch, so the tests count the writes.
  int writes = 0;

  @override
  Future<PortalSession?> read() async => _session;

  @override
  Future<void> write(PortalSession session) async {
    writes++;
    _session = session;
  }

  @override
  Future<void> clear() async => _session = null;
}
