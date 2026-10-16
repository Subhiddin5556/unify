import '../../domain/models/grades.dart';
import '../../domain/models/student.dart';
import 'portal_client.dart';
import 'portal_grades_parse.dart';
import 'portal_parse.dart';

/// The three calls Unify makes, and the paths they live at.
///
/// Everything the app knows about the portal's URL structure is in the four
/// constants below. If the portal moves a call, this is the only file that
/// changes — nothing above here spells a path.
class PortalApi {
  PortalApi(this._client);

  final PortalClient _client;

  /// `POST`, with the student's username and password; everything after it
  /// carries the bearer token this returns.
  static const String loginPath = 'login/';

  /// `GET` — the whole semester, with the register attached to every lesson.
  /// Documented in api.md.
  static const String schedulePath = 'schedule/';

  /// `GET` — the marks. A portal that does not publish them answers 404, which
  /// is treated as "no marks" rather than as a failure.
  static const String gradesPath = 'grades/';

  /// What the sign-in field is called in the request body. The portal expects
  /// the student's portal login here, which is the same thing they type on the
  /// website.
  static const String usernameField = 'username';
  static const String passwordField = 'password';

  /// Signs in, and reads whatever the portal says about the student while the
  /// reply is open — it is the one call that ever mentions them.
  Future<({String token, StudentProfile profile})> signIn({
    required String username,
    required String password,
  }) async {
    final Object? json = await _client.post(loginPath, <String, Object?>{
      usernameField: username,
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

  /// The marks, or an empty list when this portal does not publish them.
  Future<List<CourseGrades>> grades(String token) async {
    try {
      return PortalGradesParse.parse(
        await _client.get(gradesPath, token: token),
      );
    } on PortalBadReply {
      // 404 and "not what we expected" both land here. Neither is worth
      // failing a sync over: the timetable is the thing a student opened the
      // app for, and Marks can be empty.
      return const <CourseGrades>[];
    }
  }
}
