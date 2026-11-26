import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../domain/models/announcement.dart';
import '../../domain/models/grades.dart';
import '../../domain/models/student.dart';
import 'portal_client.dart';
import 'portal_curriculum_parse.dart';
import 'portal_details_parse.dart';
import 'portal_grades_parse.dart';
import 'portal_parse.dart';
import 'portal_updates_parse.dart';

/// The calls Unify makes, and the paths they live at.
///
/// Everything the app knows about the portal's URL structure is in the five
/// constants below. If the portal moves a call, this is the only file that
/// changes — nothing above here spells a path.
class PortalApi {
  PortalApi(this._client);

  final PortalClient _client;

  /// Whether this build carries an API key at all. See [PortalClient.hasApiKey].
  bool get hasApiKey => _client.hasApiKey;

  /// `POST`, with the student's portal login and password; everything after it
  /// carries the bearer token this returns.
  static const String loginPath = 'login/';

  /// `GET` — the whole semester, with the register attached to every lesson.
  static const String schedulePath = 'schedule/';

  /// `GET` — the student's photo, as JPEG bytes.
  static const String photoPath = 'photo/';

  /// `GET` — who the student is, in the portal's own words.
  ///
  /// This is where a real name and surname come from, instead of the student
  /// code they signed in with, and where the absence hours the dean's office
  /// counts come from. This side asked the portal team for either this call or
  /// the same
  /// fields on the login reply; the portal has this one, so the app reads it
  /// and still reads the login reply the same way.
  ///
  /// Asked for every few hours rather than on every sync — see `SyncPolicy` —
  /// because none of what it carries changes between two lessons.
  static const String profilePath = 'profile/';

  /// `GET` — the marks, and the GPA with them.
  ///
  /// **The portal does not have this call yet.** A 404 is read as "the portal
  /// does not publish marks", which the Grades card says plainly rather than
  /// showing an empty list of someone's results. See
  /// `portal_grades_parse.dart` for the shape being asked for.
  static const String gradesPath = 'grades/';

  /// The study plan: every semester of the degree, with final grades.
  static const String curriculumPath = 'curriculum/';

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
    final Object? json;
    try {
      json = await _client.post(
        loginPath,
        <String, Object?>{loginField: username.trim(), passwordField: password},
        // The one call with no cache behind it, and the one that pays for the
        // process's first DNS lookup and TLS handshake. See
        // `PortalClient.signInTimeout`.
        timeout: _client.signInTimeout,
      );
    } on PortalMissing catch (missing) {
      // A student code the portal has never heard of. It answers
      // `404 {"error": "Student not found"}` rather than the 401 a wrong
      // password gets — measured against the live portal, and written down
      // here so the next person does not have to find it out.
      //
      // Everywhere else a 404 means "the portal has no such call" and the app
      // stops asking for it. Here that reading was the bug: nothing on the way
      // up handled it, so it came out of `signIn` as an unhandled exception and
      // the sign-in screen's last-resort catch said "Unify can't reach the
      // portal" to a student who had simply mistyped their ID. Of the two
      // things they could have fixed, the app named the wrong one.
      //
      // Which of the two 404s this is decides which field the screen puts an
      // error under, so the portal's own words are read rather than assumed.
      // `login/` itself disappearing lands here too, and must not tell a
      // student their username does not exist: a reply this cannot recognise
      // keeps the older, vaguer reading.
      if (_isNoSuchStudent(missing.detail)) {
        throw PortalNoSuchStudent(detail: missing.detail);
      }
      throw PortalUnauthorized(detail: missing.detail ?? 'student not found');
    }

    final String? token = PortalParse.token(json);
    if (token == null) {
      // A 200 with no token is not a wrong password: it is the two sides
      // disagreeing about the shape of the reply, and saying "that password
      // didn't work" would send a student to reset a password that is fine.
      throw const PortalBadReply(detail: 'signed in, but no token came back');
    }

    _traceStudent('login/', json);

    return (
      token: token,
      profile: PortalDetailsParse.student(json, username: username),
    );
  }

  /// Whether a 404 from `login/` is "no such student" or "no such call".
  ///
  /// The portal says `{"error": "Student not found"}`, measured against the
  /// live server. Both halves have to
  /// match — something that names a student *and* says it is missing — so a
  /// 404 from the call having moved, or one with an empty body, is not read as
  /// a username nobody has heard of. Both alphabets, because the portal is
  /// bilingual and its error strings are not translated by the app.
  static bool _isNoSuchStudent(String? detail) {
    final String text = (detail ?? '').toLowerCase();
    const List<String> who = <String>[
      'student',
      'user',
      'account',
      'студент',
      'пользовател',
    ];
    const List<String> missing = <String>[
      'not found',
      'not exist',
      'unknown',
      'не найден',
      'не существует',
    ];
    return who.any(text.contains) && missing.any(text.contains);
  }

  Future<PortalSchedule> schedule(String token) async =>
      PortalParse.schedule(await _client.get(schedulePath, token: token));

  /// The student's own details: their real name, what they are studying, and
  /// the absence hours the portal's web profile shows them.
  ///
  /// Throws [PortalMissing] on a portal that does not have the call, which is
  /// what the repository remembers so it stops asking. Everything inside is
  /// optional and read under every name it might arrive under, so a field
  /// nobody has sent yet costs a line on a screen and nothing else.
  Future<PortalDetails> profile(
    String token, {
    required String username,
  }) async {
    final Object? json = await _client.get(profilePath, token: token);
    _traceStudent(profilePath, json);
    return PortalDetailsParse.parse(json, username: username);
  }

  /// This semester's marks, or [GradeBook.unavailable] when the portal has
  /// no such call.
  Future<GradeBook> grades(String token) async =>
      (await gradesReply(token)).book;

  /// The same call, with the reply that produced it.
  ///
  /// The repository keeps that raw reply so a phone with no signal can show
  /// the marks it already had instead of an empty screen. Caching the
  /// portal's own JSON rather than an encoded model means there is no second
  /// format to keep in step: what comes back out of the cache is read by the
  /// same parser, which is the one that is tested.
  Future<({GradeBook book, Object? reply})> gradesReply(String token) async {
    try {
      final Object? json = await _client.get(gradesPath, token: token);
      return (book: PortalGradesParse.parse(json), reply: json);
    } on PortalBadReply {
      // A reply this cannot read. A 404 is not caught here: the repository
      // wants to know the call is absent so it can stop asking for it.
      return (book: GradeBook.unavailable, reply: null);
    }
  }

  /// The whole study plan, or [StudyPlan.unavailable] when the portal has no
  /// such call.
  Future<StudyPlan> curriculum(String token) async =>
      (await curriculumReply(token)).plan;

  /// The same call, with the reply that produced it. See [gradesReply].
  Future<({StudyPlan plan, Object? reply})> curriculumReply(
    String token,
  ) async {
    try {
      final Object? json = await _client.get(curriculumPath, token: token);
      return (plan: PortalCurriculumParse.parse(json), reply: json);
    } on PortalBadReply {
      return (plan: StudyPlan.unavailable, reply: null);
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
      // A reply in a shape this cannot read. As with the marks, a 404 goes up
      // to the repository, which remembers it.
      return Announcements.unavailable;
    }
  }

  /// What a reply said about the student, in a debug build only.
  ///
  /// Both replies that mention them — the login and `profile/` — go through
  /// here, with their field *names* as well as their values, because a field
  /// called `fio` tells you nothing until you see what is in it. This is how
  /// the app answers "does the portal send a real name, and under what key"
  /// without anyone having to read a database: sign in with a debug build and
  /// the answer is in the log. The token is never printed, whatever it is
  /// called, and `kDebugMode` is a compile-time constant so a release build
  /// contains none of this.
  void _traceStudent(String path, Object? reply) {
    if (!kDebugMode) {
      return;
    }
    debugPrint('[portal] $path says about the student: ${_keysOf(reply)}');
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
          if (<String>[
            'token',
            'access',
            'access_token',
            'key',
            'jwt',
          ].contains(name.toLowerCase())) {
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
    } on PortalMissing {
      return null;
    } on PortalBadReply {
      return null;
    }
  }
}
