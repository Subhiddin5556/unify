import 'dart:typed_data';

import '../../domain/models/student.dart';
import 'portal_client.dart';
import 'portal_parse.dart';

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
  /// Documented in api.md.
  static const String schedulePath = 'schedule/';

  /// `GET` — the student's photo, as JPEG bytes.
  static const String photoPath = 'photo/';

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

    return (
      token: token,
      profile: PortalParse.profile(json, username: username),
    );
  }

  Future<PortalSchedule> schedule(String token) async =>
      PortalParse.schedule(await _client.get(schedulePath, token: token));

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
