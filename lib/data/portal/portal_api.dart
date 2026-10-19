import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../domain/models/announcement.dart';
import '../../domain/models/grades.dart';
import '../../domain/models/student.dart';
import 'portal_client.dart';
import 'portal_grades_parse.dart';
import 'portal_parse.dart';
import 'portal_updates_parse.dart';

/// The three calls Unify makes, and the paths they live at.
///
/// Everything the app knows about the portal's URL structure is in the four
/// constants below. If the portal moves a call, this is the only file that
/// changes — nothing above here spells a path.
class PortalApi {
  PortalApi(this._client);

  final PortalClient _client;

  /// `POST`, with the student's portal login and password; everything after it
  /// carries the bearer token this returns.
  static const String loginPath = 'login/';

  /// `GET` — the whole semester, with the register attached to every lesson.
  /// Documented in README §6.
  static const String schedulePath = 'schedule/';

  /// `GET` — the student's photo, as JPEG bytes.
  static const String photoPath = 'photo/';

  /// `GET` — the marks, and the GPA with them.
  ///
  /// **The portal does not have this call yet.** A 404 is read as "the portal
  /// does not publish marks", which the Grades card says plainly rather than
  /// showing an empty list of someone's results. See
  /// `portal_grades_parse.dart` for the shape being asked for.
  static const String gradesPath = 'grades/';

  /// `GET` — what the university has published for students to read.
  ///
  /// **The portal does not have this call yet.** A 404 is read as "the portal
  /// does not offer announcements", which the Updates tab says plainly rather
  /// than showing an empty list that looks like silence from the dean's
  /// office. See `portal_updates_parse.dart` for the shape being asked for.
  static const String updatesPath = 'updates/';

  /// What the sign-in fields are called in the request body.
  ///
  /// `student_code`, not `student_id`: the portal rejects the latter outright
  /// with `student_code (real) or student_code_proto (prototype) is required`.
  /// `student_code_proto` is the prototype portal; real logins use this one.
  static const String loginField = 'student_code';
  static const String passwordField = 'password';

  /// Signs in, and reads whatever the portal says about the student while the
  /// reply is open — it is the one call that ever mentions them.
  Future<({String token, StudentProfile profile})> signIn({
    required String username,
    required String password,
  }) async {
    // Trimmed here, where the body is built, rather than in the caller: a
    // student ID pasted or autocorrected with a space on the end is a real way
    // to be told your password is wrong.
    final Object? json = await _client.post(loginPath, <String, Object?>{
      loginField: username.trim(),
      passwordField: password,
    });

    final String? token = PortalParse.token(json);
    if (token == null) {
      // A 200 with no token is not a wrong password: it is the two sides
      // disagreeing about the shape of the reply, and saying "that password
      // didn't work" would send a student to reset a password that is fine.
      throw const PortalBadReply(detail: 'signed in, but no token came back');
    }

    // Debug builds only, and never awaited: the probe is a question for the
    // developer, not a step in anyone's sign-in.
    unawaited(probeProfile(token, json));

    return (
      token: token,
      profile: PortalParse.profile(json, username: username),
    );
  }

  Future<PortalSchedule> schedule(String token) async =>
      PortalParse.schedule(await _client.get(schedulePath, token: token));

  /// The marks and the GPA, or [Grades.unavailable] when the portal has no
  /// such call.
  Future<Grades> grades(String token) async {
    try {
      return PortalGradesParse.parse(
        await _client.get(gradesPath, token: token),
      );
    } on PortalBadReply {
      return Grades.unavailable;
    }
  }

  /// What the university has published, or [Announcements.unavailable] when
  /// the portal has no such call.
  Future<Announcements> updates(String token) async {
    try {
      return PortalUpdatesParse.parse(
        await _client.get(updatesPath, token: token),
      );
    } on PortalBadReply {
      // 404, or a reply in a shape this cannot read. Either way the app has no
      // announcements to show and should say why.
      return Announcements.unavailable;
    }
  }

  /// Asks the portal what it knows about the student, and writes the answer to
  /// the log. Debug builds only; never called in release.
  ///
  /// The question is whether a name and surname exist anywhere, and if so
  /// under what field names. It cannot be answered from outside Tajikistan —
  /// the portal refuses connections from anywhere else — so instead the app
  /// asks it on the one machine that can: a phone, once, at sign-in.
  ///
  /// It prints the keys of the sign-in reply, then tries the three paths a
  /// profile call conventionally lives at and prints what each answers. Values
  /// are printed too, because a field called `fio` tells you nothing until you
  /// see what is in it — but it is debug-only, and nothing here runs in a
  /// build a student installs.
  Future<void> probeProfile(String token, Object? loginReply) async {
    if (!kDebugMode) {
      return;
    }
    debugPrint('[portal] ── what the portal knows about the student ──');
    debugPrint('[portal] login reply keys: ${_keysOf(loginReply)}');

    for (final String path in <String>['profile/', 'me/', 'student/']) {
      try {
        final Object? reply = await _client.get(path, token: token);
        debugPrint('[portal] $path -> keys: ${_keysOf(reply)}');
      } on PortalFailure catch (e) {
        debugPrint('[portal] $path -> $e');
      }
    }
    debugPrint('[portal] ── end ──');
  }

  static String _keysOf(Object? json) {
    if (json is! Map<String, Object?>) {
      return json == null ? 'no reply' : '(not an object)';
    }
    if (json.isEmpty) {
      return '(empty object)';
    }
    return json.entries
        .map((MapEntry<String, Object?> e) {
          final String name = e.key;
          // Never print the token itself, whatever it is called.
          if (<String>['token', 'access', 'access_token', 'key', 'jwt']
              .contains(name.toLowerCase())) {
            return '$name=<token>';
          }
          final String value = e.value is Map || e.value is List
              ? '{…}'
              : '${e.value}';
          return '$name=$value';
        })
        .join(', ');
  }

  /// The student's own photo, or null when the portal has none for them.
  ///
  /// A missing photo is not a failure — plenty of accounts have none — so a 404
  /// comes back as null and the screen draws its initials instead.
  Future<Uint8List?> photo(String token) async {
    try {
      return await _client.bytes(photoPath, token: token);
    } on PortalBadReply {
      return null;
    }
  }
}
