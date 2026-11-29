import 'dart:async';
import 'dart:typed_data';

import '../../domain/exam_periods.dart';
import '../../domain/models.dart';
import '../../domain/schedule_diff.dart';
import '../../domain/timetable_data.dart';
import '../app_release_store.dart';
import '../cache/marks_cache.dart';
import '../cache/timetable_cache.dart';
import '../missing_endpoints.dart';
import '../photo_cache.dart';
import '../repository.dart';
import '../sync_policy.dart';
import 'portal_api.dart';
import 'portal_client.dart';
import 'portal_credentials.dart';
import 'portal_curriculum_parse.dart';
import 'portal_details_parse.dart';
import 'portal_grades_parse.dart';
import 'portal_parse.dart';
import 'request_gate.dart';

/// Everything the app reads, read from the university portal.
///
/// Offline-first, as the house style asks: the cache is written on every successful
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
    AppReleaseStore? releases,
    MarksCache? marks,
  }) : _now = now ?? DateTime.now,
       _missing = missing ?? InMemoryMissingEndpoints(),
       _releases = releases ?? InMemoryAppReleaseStore(),
       _marks = marks ?? MarksCache();

  final PortalApi _api;
  final MarksCache _marks;
  final PortalCredentials _credentials;
  final TimetableCache _cache;
  final PhotoCache _photos;
  final DateTime Function() _now;

  /// Which calls the portal has answered 404 to, so they are not asked for
  /// twice on every launch. See [MissingEndpoints].
  final MissingEndpoints _missing;

  /// What the portal last said about the app itself. Written on every
  /// successful sync and read by the gate in front of the router, so a floor
  /// published while the student was asleep is in force the next time they
  /// open the app. In memory by default: a repository built without one
  /// behaves as a portal that has never published a version.
  final AppReleaseStore _releases;

  /// What this is allowed to ask the portal for, and when.
  late final RequestGate _gate = RequestGate(_now);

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

  /// The one renewal in flight, if there is one.
  ///
  /// A cold start asks for the semester, the marks, the announcements and the
  /// photo almost together. With a dead token all four would otherwise sign in
  /// separately — four identical logins from one launch, which is exactly the
  /// burst this side promised never to produce again. They share this one.
  Future<PortalSession?>? _renewing;

  @override
  DateTime? get lastSyncedAt => _gate.lastSyncedAt;

  @override
  bool get isOffline => _gate.isOffline;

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
      // A sign-in is the portal answering, so whatever it was last asked to be
      // left alone about is over.
      _gate.succeeded(_now());
      // The photo and the semester are two calls to the same server, so neither
      // waits for the other: the screens ask for the semester the moment the
      // session changes, and this warms the photo cache alongside it. Not
      // awaited, because a sign-in must not sit on an image.
      unawaited(photo());
      return SignedIn(result.profile);
    } on PortalNoSuchStudent {
      return const SignInUnknownUser();
    } on PortalUnauthorized {
      return const SignInRejected();
    } on PortalUnavailable catch (e) {
      return SignInUnavailable(offline: e.reach == PortalReach.noNetwork);
    } on PortalKeyRejected {
      return const SignInBlocked();
    } on PortalBadReply {
      return const SignInBlocked();
    } on PortalFailure {
      // Every failure the portal has a name for is handled above; this is for
      // the one that gets added next. Without it, a variant nobody thought
      // about here leaves `signIn` as an unhandled exception and the sign-in
      // screen's last-resort catch reports it as an unreachable portal — which
      // is how a 404 on `login/` came to tell students to check their wi-fi.
      // A failure this does not recognise is Unify's problem, not theirs.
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
    _gate.rememberCached(snapshot?.syncedAt);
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

    if (_gate.tooSoon(force: force)) {
      // Nothing goes out. What is on the phone is either still current or the
      // last thing the portal managed to say, and both are better than a
      // request that would answer with what is already here.
      final StudentSnapshot? warm = await _cache.read(session.student.username);
      if (warm != null) {
        return _gate.isOffline ? const SyncOffline() : Synced(warm);
      }
      if (_gate.isOffline) {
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
        await _authorised(
          session,
          (PortalSession live) => _fetch(live, force: force),
        ),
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
      _gate.failed(failure);
      return const SyncOffline();
    }
  }

  @override
  Future<void> retryMarks() async {
    await _missing.forget(PortalApi.gradesPath);
    await _missing.forget(PortalApi.curriculumPath);
  }

  @override
  Future<GradeBook> grades() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return GradeBook.unavailable;
    }
    if (!await _missing.worthAsking(PortalApi.gradesPath, _now())) {
      // It answered 404 within the last day. The card says "Not available
      // yet" either way, so asking again changes nothing but the portal's
      // request count.
      return GradeBook.unavailable;
    }
    final String username = session.student.username;
    try {
      final ({GradeBook book, Object? reply}) fresh = await _authorised(
        session,
        (PortalSession live) => _api.gradesReply(live.token),
      );
      await _missing.forget(PortalApi.gradesPath);
      await _marks.writeGrades(username, fresh.reply);
      return fresh.book.asFresh(_now());
    } on PortalMissing {
      // The portal does not publish marks. Remembered, so the next launch
      // does not ask again.
      await _missing.remember(PortalApi.gradesPath, _now());
      return GradeBook.unavailable;
    } on PortalFailure {
      // Offline, or the portal said no. The marks from last time are better
      // than an empty screen, and far better than the "no marks yet" this
      // used to show a student who had plenty.
      return await _cachedGrades(username) ?? const GradeBook();
    }
  }

  Future<GradeBook?> _cachedGrades(String username) async {
    final CachedReply? cached = await _marks.readGrades(username);
    if (cached == null) return null;
    final GradeBook book = PortalGradesParse.parse(cached.reply);
    return book.isEmpty ? null : book.asCached(cached.at);
  }

  @override
  Future<StudyPlan> curriculum() async {
    final PortalSession? session = await _credentials.read();
    if (session == null) {
      return StudyPlan.unavailable;
    }
    if (!await _missing.worthAsking(PortalApi.curriculumPath, _now())) {
      return StudyPlan.unavailable;
    }
    final String username = session.student.username;
    try {
      final ({StudyPlan plan, Object? reply}) fresh = await _authorised(
        session,
        (PortalSession live) => _api.curriculumReply(live.token),
      );
      await _missing.forget(PortalApi.curriculumPath);
      await _marks.writePlan(username, fresh.reply);
      return fresh.plan.asFresh(_now());
    } on PortalMissing {
      await _missing.remember(PortalApi.curriculumPath, _now());
      return StudyPlan.unavailable;
    } on PortalFailure {
      return await _cachedPlan(username) ?? const StudyPlan();
    }
  }

  Future<StudyPlan?> _cachedPlan(String username) async {
    final CachedReply? cached = await _marks.readPlan(username);
    if (cached == null) return null;
    final StudyPlan plan = PortalCurriculumParse.parse(cached.reply);
    return plan.isEmpty ? null : plan.asCached(cached.at);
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
    _gate.reset();
    final PortalSession? session = await _credentials.read();
    if (session != null) {
      final String username = session.student.username;
      // Each one on its own, because the way out must not depend on any of
      // them. `HiveTimetableCache.clear` is a box delete, and a box that has
      // been closed under the app throws — which used to take this whole
      // method down, so the credentials below were never cleared and the
      // student simply could not sign out. One store that will not empty
      // must not keep the other three full, or keep them signed in.
      await _quietly(() => _cache.clear(username));
      await _quietly(() => _photos.clear(username));
      // Their marks, which are the most personal thing this app holds: every
      // course they are taking, who teaches it, and what they scored. This
      // was missed when the cache was added, so a student's mark book stayed
      // in preferences after they signed out — on a shared phone, for the
      // next person to be handed along with it.
      await _quietly(() => _marks.clear(username));
      await _quietly(
        () => _missing.forget('${PortalApi.photoPath}$username'),
      );
    }
    await _quietly(_credentials.clear);
  }

  /// Runs [step] and swallows whatever it throws.
  ///
  /// Only for signing out, where every step is a deletion and the worst a
  /// failure can leave behind is data the next sign-in overwrites.
  static Future<void> _quietly(Future<void> Function() step) async {
    try {
      await step();
    } on Object {
      // Deliberately silent. See signOut.
    }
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
  /// the dean's office actually uses — the absence hours come from. The first
  /// two change once a semester at most, so it is asked for once every
  /// [SyncPolicy.detailsFreshFor] rather than beside every schedule: the
  /// common sync stays exactly one request.
  ///
  /// **[force] asks for it anyway**, and that is what a pull-to-refresh is.
  /// The absence figure is the one thing on that reply that moves during a
  /// day — it moves the moment a teacher fills in a register — and it was the
  /// one thing a student could not refresh: `force` reached the gate, opened
  /// it, and then stopped here, so pulling re-read the timetable and showed
  /// the same absence count for up to two hours. A student who has just been
  /// marked absent and pulls to check is asking this exact question, and the
  /// answer was a number from before it happened.
  Future<StudentSnapshot> _fetch(
    PortalSession session, {
    required bool force,
  }) async {
    final StudentProfile student = session.student;
    final PortalSchedule schedule = await _api.schedule(session.token);

    final StudentSnapshot? previous = await _cache.read(student.username);
    final DateTime at = _now();

    final DateTime? detailsAt = previous?.detailsAt;
    final bool detailsDue =
        force ||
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
    // was dropped or moved — and the only place that decides what a change
    // published today is allowed to rewrite. The days a student has already
    // lived through, it is not: see `scheduleDiff`.
    final ({List<DatedLesson> lessons, List<ScheduleChange> changes}) diff =
        scheduleDiff(
          previous: previous?.data.dated ?? const <DatedLesson>[],
          fresh: schedule.lessons,
          from: at,
          // The record runs with the semester. Null while the portal has not
          // published one, which keeps whatever is on the phone rather than
          // dropping a student's own history on a reply that says nothing.
          recordedFrom: schedule.semester?.startDate,
        );

    final StudentSnapshot snapshot = StudentSnapshot(
      student: known,
      syncedAt: at,
      detailsAt: details != null ? at : detailsAt,
      data: TimetableData(
        semester: schedule.semester,
        dated: diff.lessons,
        periods: examPeriods(diff.lessons),
        // Re-counted over the timetable the diff produced, not the one the
        // reply carried. The two are no longer the same list: a day that has
        // already happened keeps what the app recorded for it, so a subject
        // whose lessons the portal has stopped sending would otherwise lose
        // its card off the Courses screen while its absences went on showing
        // in the list beside it.
        //
        // Only the portal's own rows go in. Its summary sees lessons this app
        // was never given, so nothing counted here may replace one — which is
        // the same rule `withDerivedSubjects` applies, handed the fuller list.
        attendance: withDerivedSubjects(<CourseAttendance>[
          for (final CourseAttendance row in schedule.attendance)
            if (row.fromPortal) row,
        ], diff.lessons),
        // The portal's own figure wherever it gives one — `profile/` first,
        // because that is the page the dean's office reads, then the top of
        // the schedule reply. What the last sync was told stands
        // in whenever this one did not ask or could not be answered, so a bad
        // connection does not drop the card back to counting lessons for two
        // hours. With none of them it counts lessons, which is true but is not
        // the number a student is judged on.
        absenceHours:
            details?.absenceHours ??
            schedule.absenceHours ??
            (details == null ? previous?.data.absenceHours : null),
        // The limit is kept across syncs unconditionally, where the figure
        // beside it used to be kept only when `profile/` was not asked.
        //
        // That distinction was wrong for this one. An allowance does not
        // change mid-semester, and the moment the portal publishes one the app
        // should never go back to the university's general number: a card that
        // reads "30 / 36" on one launch and "30 / 48" on the next is telling a
        // student two different things about whether they can sit their exams.
        // So the only thing that replaces a portal limit is another portal
        // limit, and signing out is what forgets it.
        absenceLimit:
            details?.absenceLimit ??
            schedule.absenceLimit ??
            previous?.data.absenceLimit,
      ),
      changes: changesWorthKeeping(
        previous: previous?.changes ?? const <ScheduleChange>[],
        fresh: diff.changes,
        at: at,
      ),
    );

    await _cache.write(snapshot);
    // Whatever the portal says about the app, exactly as it said it — an
    // empty block included, because that is how a floor gets lifted again.
    // Never allowed to cost a sync: a student's timetable does not depend on
    // this, and a store that will not write must not throw away the reply.
    try {
      await _releases.write(schedule.release);
    } on Object {
      // Deliberately quiet.
    }
    _gate.succeeded(at);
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
}
