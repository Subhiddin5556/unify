import '../../domain/dates.dart';
import '../../domain/exam_periods.dart';
import '../../domain/models.dart';
import '../../domain/schedule_diff.dart';
import '../../domain/timetable_data.dart';
import '../cache/timetable_cache.dart';
import '../repository.dart';
import 'portal_api.dart';
import 'portal_client.dart';
import 'portal_credentials.dart';
import 'portal_parse.dart';

/// Everything the app reads, read from the university portal.
///
/// Offline-first, as readme §10 asks: the cache is written on every successful
/// sync and is what the screens render first, so a relaunch on the bus paints
/// last night's timetable instantly and corrects it a moment later if it can.
class PortalRepository implements UnifyRepository {
  // Positional, because Dart forbids a named parameter that starts with an
  // underscore, and these three fields are private.
  PortalRepository(
    this._api,
    this._credentials,
    this._cache, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;


  final PortalApi _api;
  final PortalCredentials _credentials;
  final TimetableCache _cache;
  final DateTime Function() _now;

  /// How many changes the "what changed" list keeps. More than a screenful of
  /// them is a timetable being rebuilt, not news.
  static const int _maxChanges = 30;

  DateTime? _lastSyncedAt;
  bool _isOffline = false;

  @override
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @override
  bool get isOffline => _isOffline;

  @override
  Future<StudentProfile?> signedIn() async =>
      (await _credentials.read())?.student;

  @override
  Future<SignInResult> signIn({
    required String username,
    required String password,
    required bool staySignedIn,
  }) async {
    try {
      final ({String token, StudentProfile profile}) result = await _api
          .signIn(username: username.trim(), password: password);
      await _credentials.write(
        PortalSession(
          student: result.profile,
          token: result.token,
          password: staySignedIn ? password : null,
        ),
      );
      _isOffline = false;
      return SignedIn(result.profile);
    } on PortalUnauthorized {
      return const SignInRejected();
    } on PortalUnavailable {
      return const SignInUnavailable();
    } on PortalKeyRejected {
      return const SignInBlocked();
    } on PortalBadReply {
      return const SignInBlocked();
    }
  }

  @override
  Future<StudentSnapshot?> cached() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return null;
    }
    final StudentSnapshot? snapshot = await _cache.read(
      session.student.username,
    );
    _lastSyncedAt ??= snapshot?.syncedAt;
    return snapshot;
  }

  @override
  Future<SyncOutcome> sync() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return const SyncSignedOut();
    }

    try {
      return Synced(await _fetch(session.student, session.token));
    } on PortalUnauthorized {
      return _signInAgain(session);
    } on PortalFailure {
      // Unreachable, rate limited, refused outright, or an answer the app
      // could not read. None of them is the student's problem and none of them
      // is a reason to throw away a perfectly good cached semester.
      _isOffline = true;
      return const SyncOffline();
    }
  }

  @override
  Future<void> signOut() async {
    final PortalSession? session = await _credentials.read();
    if (session != null) {
      await _cache.clear(session.student.username);
    }
    await _credentials.clear();
    _lastSyncedAt = null;
    _isOffline = false;
  }

  /// A token the portal has stopped accepting.
  ///
  /// Tokens expire mid-semester, which must not read as being thrown out of
  /// the app. If the student asked to stay signed in, their password is in the
  /// keystore and the app signs back in without saying anything. If not, or if
  /// the password no longer works — they changed it on the website — there is
  /// nothing for it but to ask them again.
  Future<SyncOutcome> _signInAgain(PortalSession session) async {
    final String? password = session.password;
    if (password == null) {
      await _credentials.clear();
      return const SyncSignedOut();
    }

    try {
      final ({String token, StudentProfile profile}) result = await _api
          .signIn(username: session.student.username, password: password);
      await _credentials.updateToken(result.token);
      return Synced(await _fetch(result.profile, result.token));
    } on PortalUnauthorized {
      // The password itself is no longer right. Keep the cache — they will
      // almost certainly sign in as themselves again — but forget the session.
      await _credentials.clear();
      return const SyncSignedOut();
    } on PortalFailure {
      _isOffline = true;
      return const SyncOffline();
    }
  }

  /// One round trip's worth of portal: the semester, and the marks beside it.
  Future<StudentSnapshot> _fetch(StudentProfile student, String token) async {
    // Fetched together: they are two calls to the same server and a student
    // waiting for their timetable should not also wait for their marks.
    final List<Object> replies = await Future.wait(<Future<Object>>[
      _api.schedule(token),
      _api.grades(token),
    ]);
    final PortalSchedule schedule = replies[0] as PortalSchedule;
    final List<CourseGrades> grades = replies[1] as List<CourseGrades>;

    final StudentSnapshot? previous = await _cache.read(student.username);
    final DateTime at = _now();

    // What changed since the last sync. The portal only ever describes how
    // things are now, so this is the only place the app can learn that a class
    // was dropped or moved.
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) diff =
        scheduleDiff(
          previous: previous?.data.dated ?? const <DatedLesson>[],
          fresh: schedule.lessons,
          from: at,
        );

    final StudentSnapshot snapshot = StudentSnapshot(
      student: student,
      syncedAt: at,
      data: TimetableData(
        semester: schedule.semester,
        dated: diff.lessons,
        periods: examPeriods(diff.lessons),
        attendance: schedule.attendance,
        grades: grades,
      ),
      changes: _changesWorthKeeping(previous, diff.changes, at),
    );

    await _cache.write(snapshot);
    _lastSyncedAt = at;
    _isOffline = false;
    return snapshot;
  }

  /// The "what changed" list, across syncs rather than only the last one.
  ///
  /// The app syncs every time it is opened, so a student who looks once a day
  /// would otherwise be shown whatever the 09:05 sync found and never the
  /// 09:00 one. Changes are kept while the day they affect is still ahead, and
  /// dropped the moment it is over: that a Tuesday class moved is not worth
  /// saying on Wednesday.
  List<ScheduleChange> _changesWorthKeeping(
    StudentSnapshot? previous,
    List<ScheduleChange> fresh,
    DateTime at,
  ) {
    final List<ScheduleChange> kept = <ScheduleChange>[
      for (final ScheduleChange change
          in previous?.changes ?? const <ScheduleChange>[])
        if (!change.lesson.date.isBefore(Dates.only(at))) change,
    ];

    final Set<String> seen = <String>{
      for (final ScheduleChange change in kept)
        '${change.kind.name}|${change.lesson.slotKey}',
    };
    for (final ScheduleChange change in fresh) {
      if (seen.add('${change.kind.name}|${change.lesson.slotKey}')) {
        kept.add(change);
      }
    }

    kept.sort((ScheduleChange a, ScheduleChange b) {
      final int byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.lesson.start.compareTo(b.lesson.start);
    });
    return List<ScheduleChange>.unmodifiable(
      kept.length > _maxChanges ? kept.sublist(0, _maxChanges) : kept,
    );
  }
}
