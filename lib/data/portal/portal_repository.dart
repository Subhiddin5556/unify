import 'dart:async';
import 'dart:typed_data';

import '../../domain/dates.dart';
import '../../domain/exam_periods.dart';
import '../../domain/models.dart';
import '../../domain/schedule_diff.dart';
import '../../domain/timetable_data.dart';
import '../cache/timetable_cache.dart';
import '../photo_cache.dart';
import '../repository.dart';
import 'portal_api.dart';
import 'portal_client.dart';
import 'portal_credentials.dart';
import 'portal_parse.dart';

/// Everything the app reads, read from the university portal.
///
/// Offline-first, as README §4 asks: the cache is written on every successful
/// sync and is what the screens render first, so a relaunch on the bus paints
/// last night's timetable instantly and corrects it a moment later if it can.
///
/// Every call that carries a token goes through [_authorised], so a token the
/// portal has quietly expired is replaced from the kept password and the call
/// is retried once. That is the whole of "stay signed in": there is no refresh
/// endpoint to call and no session to keep alive, only a login to make again.
class PortalRepository implements UnifyRepository {
  // Positional, because Dart forbids a named parameter that starts with an
  // underscore, and these three fields are private.
  PortalRepository(
    this._api,
    this._credentials,
    this._cache,
    this._photos, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final PortalApi _api;
  final PortalCredentials _credentials;
  final TimetableCache _cache;
  final PhotoCache _photos;
  final DateTime Function() _now;

  /// How many changes the "what changed" list keeps. More than a screenful of
  /// them is a timetable being rebuilt, not news.
  static const int _maxChanges = 30;

  DateTime? _lastSyncedAt;
  bool _isOffline = false;

  /// The one renewal in flight, if there is one.
  ///
  /// A cold start asks for the semester, the marks, the announcements and the
  /// photo almost together. With a dead token all four would otherwise sign in
  /// separately — four identical logins from one launch, which is exactly the
  /// burst README §6 asks this side never to produce again. They share this one.
  Future<PortalSession?>? _renewing;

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
      final ({String token, StudentProfile profile}) result = await _api.signIn(
        username: username,
        password: password,
      );
      // The password only if they asked to stay signed in — and then exactly
      // as typed, because it is what a renewal will send.
      await _credentials.write(
        PortalSession(
          student: result.profile,
          token: result.token,
          password: staySignedIn ? password : null,
        ),
      );
      _isOffline = false;
      // The photo and the semester are two calls to the same server, so neither
      // waits for the other: the screens ask for the semester the moment the
      // session changes, and this warms the photo cache alongside it. Not
      // awaited, because a sign-in must not sit on an image.
      unawaited(photo());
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
      return Synced(
        await _authorised(
          session,
          (PortalSession live) => _fetch(live.student, live.token),
        ),
      );
    } on PortalUnauthorized {
      // Either there was no password to renew with, or the portal refused it.
      // Both mean the same thing from here: only the student can fix this. The
      // cache is left alone, because they will almost certainly sign in as
      // themselves.
      await _credentials.clear();
      return const SyncSignedOut();
    } on PortalFailure {
      // Unreachable, rate limited, refused outright, or an answer the app
      // could not read. None of them is the student's problem and none of them
      // is a reason to throw away a perfectly good cached semester.
      _isOffline = true;
      return const SyncOffline();
    }
  }

  @override
  Future<Grades> grades() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return Grades.unavailable;
    }
    try {
      return await _authorised(
        session,
        (PortalSession live) => _api.grades(live.token),
      );
    } on PortalFailure {
      // Offline, or the portal said no. Not cached: there is no endpoint to
      // cache from yet, and persisting a shape nobody has sent is work to
      // undo. A pull refreshes it.
      return const Grades();
    }
  }

  @override
  Future<Announcements> announcements() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return Announcements.unavailable;
    }
    try {
      return await _authorised(
        session,
        (PortalSession live) => _api.updates(live.token),
      );
    } on PortalFailure {
      // Offline, or the portal said no. Not cached: there is no endpoint to
      // cache from yet, and guessing at a shape to persist would be work to
      // undo. The tab shows its empty state and a pull refreshes it.
      return const Announcements();
    }
  }

  @override
  Future<Uint8List?> photo() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return null;
    }
    final String username = session.student.username;

    final Uint8List? cached = await _photos.read(username);
    if (cached != null) {
      return cached;
    }
    try {
      final Uint8List? fresh = await _authorised(
        session,
        (PortalSession live) => _api.photo(live.token),
      );
      if (fresh != null) {
        await _photos.write(username, fresh);
      }
      return fresh;
    } on PortalFailure {
      // Offline, or the portal said no. Initials are a perfectly good answer.
      return null;
    }
  }

  @override
  Future<void> signOut() async {
    _renewing = null;
    final PortalSession? session = await _credentials.read();
    if (session != null) {
      await _cache.clear(session.student.username);
      await _photos.clear(session.student.username);
    }
    await _credentials.clear();
    _lastSyncedAt = null;
    _isOffline = false;
  }

  /// Runs a call that needs a bearer token, replacing a dead one once.
  ///
  /// The portal expires tokens on its own schedule and has no refresh call, so
  /// "the token stopped working" is an ordinary Tuesday rather than an
  /// exception — and the only thing that distinguishes it from a wrong
  /// password is whether signing in again works. This tries exactly that,
  /// once, and gives up the moment the second attempt is refused: a password
  /// the portal has rejected is not worth sending a third time.
  ///
  /// [PortalUnauthorized] still comes out of here when there was no password
  /// to renew with or the renewal was refused. Only [sync] turns that into an
  /// ended session — the marks, the announcements and the photo each have a
  /// quiet empty state, and none of them is grounds for signing someone out.
  Future<T> _authorised<T>(
    PortalSession session,
    Future<T> Function(PortalSession session) call,
  ) async {
    try {
      return await call(session);
    } on PortalUnauthorized {
      if (!session.canRenew) {
        rethrow;
      }
      final PortalSession? renewed = await _renew(session);
      if (renewed == null) {
        rethrow;
      }
      return await call(renewed);
    }
  }

  /// Signs in again with the kept password and stores the new token.
  ///
  /// Null when there is nothing to renew with. Throws what signing in throws:
  /// a [PortalUnauthorized] here means the password itself is wrong now, which
  /// is the one case the student has to be told about.
  Future<PortalSession?> _renew(PortalSession dead) =>
      _renewing ??= _signInAgain(dead).whenComplete(() => _renewing = null);

  Future<PortalSession?> _signInAgain(PortalSession dead) async {
    final String? password = dead.password;
    if (password == null) {
      return null;
    }
    final ({String token, StudentProfile profile}) result = await _api.signIn(
      username: dead.student.username,
      password: password,
    );
    // The profile comes back with the token, so a student whose group or
    // speciality changed mid-semester is corrected by the renewal too.
    final PortalSession fresh = dead.renewed(
      student: result.profile,
      token: result.token,
    );
    await _credentials.write(fresh);
    return fresh;
  }

  /// One round trip's worth of portal: the semester, and the marks beside it.
  Future<StudentSnapshot> _fetch(StudentProfile student, String token) async {
    final PortalSchedule schedule = await _api.schedule(token);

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
        absenceHours: schedule.absenceHours,
        absenceLimit: schedule.absenceLimit,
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
