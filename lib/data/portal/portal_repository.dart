import 'dart:async';
import 'dart:typed_data';

import '../../domain/dates.dart';
import '../../domain/exam_periods.dart';
import '../../domain/models.dart';
import '../../domain/schedule_diff.dart';
import '../../domain/timetable_data.dart';
import '../cache/timetable_cache.dart';
import '../missing_endpoints.dart';
import '../photo_cache.dart';
import '../repository.dart';
import '../sync_policy.dart';
import 'portal_api.dart';
import 'portal_client.dart';
import 'portal_credentials.dart';
import 'portal_details_parse.dart';
import 'portal_parse.dart';

/// Everything the app reads, read from the university portal.
///
/// Offline-first, as `docs/architecture.md` asks: the cache is written on every successful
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
    MissingEndpoints? missing,
  }) : _now = now ?? DateTime.now,
       _missing = missing ?? InMemoryMissingEndpoints();

  final PortalApi _api;
  final PortalCredentials _credentials;
  final TimetableCache _cache;
  final PhotoCache _photos;
  final DateTime Function() _now;

  /// Which calls the portal has answered 404 to, so they are not asked for
  /// twice on every launch. See [MissingEndpoints].
  final MissingEndpoints _missing;

  /// How many changes the "what changed" list keeps. More than a screenful of
  /// them is a timetable being rebuilt, not news.
  static const int _maxChanges = 30;

  DateTime? _lastSyncedAt;
  bool _isOffline = false;

  /// The sync in flight, if there is one.
  ///
  /// A resume and a pull landing together, or two screens mounting at once,
  /// are one request and one answer. Without this they were two of each, and
  /// the second one's diff compared the fresh timetable against itself.
  Future<SyncOutcome>? _syncing;

  /// Whether the sync in flight is a pull-to-refresh rather than an ordinary
  /// one, which decides whether another pull can join it or has to wait.
  bool _forcing = false;

  /// The photo fetch in flight. Signing in starts one, and the Profile screen
  /// asks for the same photo a frame later.
  Future<Uint8List?>? _fetchingPhoto;

  /// Nothing goes out before this, and how long the next wait is.
  ///
  /// Set when the portal could not answer: a portal having a bad afternoon
  /// must not be held under by every phone that noticed. Cleared by the first
  /// reply that works. See [SyncPolicy].
  DateTime? _quietUntil;
  Duration? _backoff;

  /// The one renewal in flight, if there is one.
  ///
  /// A cold start asks for the semester, the marks, the announcements and the
  /// photo almost together. With a dead token all four would otherwise sign in
  /// separately — four identical logins from one launch, which is exactly the
  /// burst `docs/portal-api.md` asks this side never to produce again. They share this one.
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
    if (!_api.hasApiKey) {
      // Nothing to send. Asking anyway would cost a 403 and answer with the
      // wrong explanation.
      return const SignInNoKey();
    }
    try {
      final ({String token, StudentProfile profile}) result = await _api.signIn(
        username: username,
        password: password,
      );
      // The password only if they asked to stay signed in — and then exactly
      // as typed, because it is what a renewal will send.
      //
      // A store that refuses must not undo a login the portal has granted.
      // `KeystorePortalCredentials` keeps this launch's copy in memory for
      // exactly that reason; this catch is the second line, for any store at
      // all. The cost of landing here is retyping a password on the next
      // launch, which is a smaller thing than being told the login failed
      // when it did not.
      try {
        await _credentials.write(
          PortalSession(
            student: result.profile,
            token: result.token,
            password: staySignedIn ? password : null,
          ),
        );
      } on Object {
        // Deliberately quiet, and deliberately not a failure.
      }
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
  Future<SyncOutcome> sync({bool force = false}) {
    final Future<SyncOutcome>? live = _syncing;
    if (live == null) {
      return _begin(force: force);
    }
    if (!force || _forcing) {
      // Already asking, and asking at least as hard as this caller wants.
      // Everybody waiting gets the same answer rather than their own copy of
      // the same request.
      return live;
    }
    // A pull-to-refresh landing on top of an ordinary sync, which may be a
    // moment away from deciding it has nothing to do. It waits for that one
    // and then asks properly: a student who pulls must never be answered by a
    // request that was never sent.
    return live.then((SyncOutcome _) => _begin(force: true));
  }

  Future<SyncOutcome> _begin({required bool force}) {
    _forcing = force;
    final Future<SyncOutcome> run = _fetchSemester(force: force);
    _syncing = run;
    unawaited(
      run.whenComplete(() {
        // Only if nothing has started since: a queued pull replaces this.
        if (identical(_syncing, run)) {
          _syncing = null;
          _forcing = false;
        }
      }),
    );
    return run;
  }

  Future<SyncOutcome> _fetchSemester({required bool force}) async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return const SyncSignedOut();
    }

    final DateTime at = _now();
    if (_tooSoon(at, force: force)) {
      // Nothing goes out. What is on the phone is either still current or the
      // last thing the portal managed to say, and both are better than a
      // request that would answer with what is already here.
      final StudentSnapshot? warm = await _cache.read(session.student.username);
      if (warm != null) {
        return _isOffline ? const SyncOffline() : Synced(warm);
      }
      if (_isOffline) {
        // A first sign-in against a portal that is down. There is nothing to
        // show and nothing to be gained by asking again this minute — the
        // backoff is the whole point, and it must not be skipped just because
        // this phone has no semester yet.
        return const SyncOffline();
      }
      // Nothing cached, and nothing has failed: whatever made this look too
      // soon, there is genuinely nothing here, so ask.
    }

    try {
      return Synced(
        await _authorised(session, (PortalSession live) => _fetch(live)),
      );
    } on PortalUnauthorized {
      // Either there was no password to renew with, or the portal refused it.
      // Both mean the same thing from here: only the student can fix this. The
      // cache is left alone, because they will almost certainly sign in as
      // themselves.
      await _credentials.clear();
      return const SyncSignedOut();
    } on PortalFailure catch (failure) {
      // Unreachable, rate limited, refused outright, or an answer the app
      // could not read. None of them is the student's problem and none of them
      // is a reason to throw away a perfectly good cached semester.
      _isOffline = true;
      _quieten(at, failure);
      return const SyncOffline();
    }
  }

  /// Whether this sync would be asking the portal for what it just said.
  ///
  /// Resuming the app is not news: a student who switches to a chat and back
  /// four times in a lecture used to send four whole semesters down the wire.
  /// A pull-to-refresh is news — somebody is standing there asking — so it
  /// clears every gate but the few seconds that separate one pull from the
  /// next, and reaches a portal that is in its backoff window too.
  bool _tooSoon(DateTime at, {required bool force}) {
    final DateTime? last = _lastSyncedAt;
    final Duration floor = force ? SyncPolicy.pullFloor : SyncPolicy.freshFor;
    // Absolute, so a phone whose clock jumped backwards syncs rather than
    // going quiet until the clock catches up.
    if (last != null && at.difference(last).abs() < floor) {
      return true;
    }
    if (force) {
      return false;
    }
    final DateTime? quiet = _quietUntil;
    return quiet != null && at.isBefore(quiet);
  }

  /// Leaves the portal alone for a while after it could not answer.
  void _quieten(DateTime at, PortalFailure failure) {
    final Duration? asked = failure is PortalUnavailable
        ? failure.retryAfter
        : null;
    // The portal's own `Retry-After` beats any interval this app could pick.
    final Duration wait = asked ?? SyncPolicy.backoffAfter(_backoff);
    _backoff = wait;
    _quietUntil = at.add(wait);
  }

  @override
  Future<Grades> grades() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return Grades.unavailable;
    }
    if (!await _missing.worthAsking(PortalApi.gradesPath, _now())) {
      // It answered 404 within the last day. The card says "Not available
      // yet" either way, so asking again changes nothing but the portal's
      // request count.
      return Grades.unavailable;
    }
    try {
      final Grades fresh = await _authorised(
        session,
        (PortalSession live) => _api.grades(live.token),
      );
      await _missing.forget(PortalApi.gradesPath);
      return fresh;
    } on PortalMissing {
      // The portal does not publish marks. Remembered, so the next launch
      // does not ask again.
      await _missing.remember(PortalApi.gradesPath, _now());
      return Grades.unavailable;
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
    if (!await _missing.worthAsking(PortalApi.updatesPath, _now())) {
      return Announcements.unavailable;
    }
    try {
      final Announcements fresh = await _authorised(
        session,
        (PortalSession live) => _api.updates(live.token),
      );
      await _missing.forget(PortalApi.updatesPath);
      return fresh;
    } on PortalMissing {
      await _missing.remember(PortalApi.updatesPath, _now());
      return Announcements.unavailable;
    } on PortalFailure {
      // Offline, or the portal said no. Not cached: there is no endpoint to
      // cache from yet, and guessing at a shape to persist would be work to
      // undo. The tab shows its empty state and a pull refreshes it.
      return const Announcements();
    }
  }

  @override
  Future<Uint8List?> photo() {
    final Future<Uint8List?>? live = _fetchingPhoto;
    if (live != null) {
      // Signing in warms the photo, and Profile asks for it a frame later.
      // One fetch, two callers.
      return live;
    }
    return _fetchingPhoto = _fetchPhoto().whenComplete(
      () => _fetchingPhoto = null,
    );
  }

  Future<Uint8List?> _fetchPhoto() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return null;
    }
    final String username = session.student.username;

    final Uint8List? cached = await _photos.read(username);
    if (cached != null) {
      return cached;
    }
    // An account with no photograph 404s every single time, and the file cache
    // has nothing to remember — so without this, every launch sent one request
    // to be told again that there is no picture. Keyed by student, because
    // whether there is a photo is a fact about them and not about the portal.
    final String key = '${PortalApi.photoPath}$username';
    if (!await _missing.worthAsking(key, _now())) {
      return null;
    }
    try {
      final Uint8List? fresh = await _authorised(
        session,
        (PortalSession live) => _api.photo(live.token),
      );
      if (fresh != null) {
        await _photos.write(username, fresh);
        await _missing.forget(key);
      } else {
        // A 404: this account has no photograph. An ordinary state, and the
        // avatar draws their initials.
        await _missing.remember(key, _now());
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
    _syncing = null;
    _forcing = false;
    _fetchingPhoto = null;
    _quietUntil = null;
    _backoff = null;
    final PortalSession? session = await _credentials.read();
    if (session != null) {
      await _cache.clear(session.student.username);
      await _photos.clear(session.student.username);
      await _missing.forget(
        '${PortalApi.photoPath}${session.student.username}',
      );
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
    // speciality changed mid-semester is corrected by the renewal too —
    // merged, not replaced, because the login reply is the thinner of the two
    // and must not wipe out what `GET profile/` has already said.
    final PortalSession fresh = dead.renewed(
      student: dead.student.mergedWith(result.profile),
      token: result.token,
    );
    await _credentials.write(fresh);
    return fresh;
  }

  /// One sync's worth of portal: the semester, and the student's own details
  /// when they are due.
  ///
  /// `GET profile/` is where the real name, the speciality and — the number
  /// the dean's office actually uses — the absence hours come from. None of
  /// those changes minute to minute, so it is asked for once every
  /// [SyncPolicy.detailsFreshFor] rather than beside every schedule: the
  /// common sync stays exactly one request.
  Future<StudentSnapshot> _fetch(PortalSession session) async {
    final StudentProfile student = session.student;
    final PortalSchedule schedule = await _api.schedule(session.token);

    final StudentSnapshot? previous = await _cache.read(student.username);
    final DateTime at = _now();

    final DateTime? detailsAt = previous?.detailsAt;
    final bool detailsDue =
        detailsAt == null ||
        at.difference(detailsAt).abs() >= SyncPolicy.detailsFreshFor;
    final PortalDetails? details = detailsDue ? await _details(session) : null;
    final StudentProfile known = details == null
        ? student
        : student.mergedWith(details.student);
    if (details != null && known != student) {
      // The portal knows their name; this phone now does too, for the next
      // launch as well as this one.
      await _credentials.write(session.withStudent(known));
    }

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
      student: known,
      syncedAt: at,
      detailsAt: details != null ? at : detailsAt,
      data: TimetableData(
        semester: schedule.semester,
        dated: diff.lessons,
        periods: examPeriods(diff.lessons),
        attendance: schedule.attendance,
        // The portal's own figure wherever it gives one — `profile/` first,
        // because that is the page the dean's office reads, then the top of
        // the schedule reply (`docs/portal-api.md`). What the last sync was told stands
        // in whenever this one did not ask or could not be answered, so a bad
        // connection does not drop the card back to counting lessons for two
        // hours. With none of them it counts lessons, which is true but is not
        // the number a student is judged on.
        absenceHours:
            details?.absenceHours ??
            schedule.absenceHours ??
            (details == null ? previous?.data.absenceHours : null),
        absenceLimit:
            details?.absenceLimit ??
            schedule.absenceLimit ??
            (details == null ? previous?.data.absenceLimit : null),
      ),
      changes: _changesWorthKeeping(previous, diff.changes, at),
    );

    await _cache.write(snapshot);
    _lastSyncedAt = at;
    _isOffline = false;
    // It answered, so whatever it was last asked to be left alone about is
    // over.
    _quietUntil = null;
    _backoff = null;
    return snapshot;
  }

  /// `GET profile/`, or null when the portal could not or would not answer.
  ///
  /// Never throws, and never ends a session: a name is not worth a trip back
  /// to the sign-in screen, and the timetable beside it is what the student
  /// opened the app for. A 404 is remembered like any other absent call, so a
  /// portal without this endpoint is asked once a day rather than every sync.
  Future<PortalDetails?> _details(PortalSession session) async {
    if (!await _missing.worthAsking(PortalApi.profilePath, _now())) {
      return null;
    }
    try {
      final PortalDetails details = await _api.profile(
        session.token,
        username: session.student.username,
      );
      await _missing.forget(PortalApi.profilePath);
      return details;
    } on PortalMissing {
      await _missing.remember(PortalApi.profilePath, _now());
      return null;
    } on PortalFailure {
      return null;
    }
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
