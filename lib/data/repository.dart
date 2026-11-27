import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../domain/models.dart';
import '../domain/schedule_diff.dart';
import '../domain/timetable_data.dart';

/// What happened when a student typed their portal details.
///
/// Four outcomes, because the sign-in screen says something different about
/// each. The house style does not allow a raw error on screen, so the failure a
/// repository saw is turned into one of these and the words are chosen above.
@immutable
sealed class SignInResult {
  const SignInResult();
}

final class SignedIn extends SignInResult {
  const SignedIn(this.student);
  final StudentProfile student;
}

/// The portal said no to a username it does have: the password is wrong.
///
/// A username it has never heard of is [SignInUnknownUser]. This one is a 401,
/// which the portal sends when the account exists and the password does not
/// match it.
final class SignInRejected extends SignInResult {
  const SignInRejected();
}

/// No account has that username. The portal says so itself, with a 404 rather
/// than the 401 a wrong password gets, so the screen can put the error under
/// the username field instead of making the student guess which half to fix.
final class SignInUnknownUser extends SignInResult {
  const SignInUnknownUser();
}

/// Nothing answered. Worth trying again, and never the student's doing.
///
/// [offline] separates the two reasons, because the useful next move is not
/// the same: a phone with no network needs the student to do something about
/// the network, and a portal that will not answer needs them to wait. Both
/// used to arrive as "No connection. Check your internet and try again." —
/// which sends somebody to their wifi settings while the university's server
/// is the thing that is down.
final class SignInUnavailable extends SignInResult {
  const SignInUnavailable({required this.offline});

  /// True when this phone could not reach the network at all.
  final bool offline;
}

/// The portal refused Unify rather than the student — a withdrawn API key, or
/// a reply the app could not read. Never the student's fault, and never shown
/// as a wrong password.
final class SignInBlocked extends SignInResult {
  const SignInBlocked();
}

/// This build has no API key at all, so the portal will refuse everything.
///
/// Only a developer ever sees it: a shipped build is built by `build.sh`,
/// which passes `env/portal.json`. A plain `flutter run`, or pressing Run in
/// Xcode before the defines have been written, does not — and the 403 that
/// follows otherwise reads as "can't reach the portal", which sends somebody
/// to check their wi-fi instead of how they built the app.
final class SignInNoKey extends SignInResult {
  const SignInNoKey();
}

/// Everything this device knows about one student, at one moment.
@immutable
final class StudentSnapshot {
  const StudentSnapshot({
    required this.student,
    required this.data,
    required this.syncedAt,
    this.detailsAt,
    this.changes = const <ScheduleChange>[],
  });

  final StudentProfile student;
  final TimetableData data;

  /// When this came from the portal.
  final DateTime syncedAt;

  /// When `GET profile/` was last asked — the student's name, speciality and
  /// absence hours. Null when it never has been.
  ///
  /// Kept beside the semester because it decides whether the next sync is one
  /// request or two: a name does not change between lessons. See `SyncPolicy`.
  final DateTime? detailsAt;

  /// What the sync that produced it changed, newest first on screen. Kept with
  /// the snapshot so "what changed" survives a relaunch.
  final List<ScheduleChange> changes;
}

/// What a sync produced.
@immutable
sealed class SyncOutcome {
  const SyncOutcome();
}

final class Synced extends SyncOutcome {
  const Synced(this.snapshot);
  final StudentSnapshot snapshot;
}

/// The portal could not be reached. Whatever is cached stands, and the app says
/// quietly how old it is.
final class SyncOffline extends SyncOutcome {
  const SyncOffline();
}

/// The portal no longer accepts this device, and signing in again is the only
/// way forward.
///
/// Not an expired token on its own: a student who stayed signed in has their
/// token renewed from the kept password without ever seeing this. This is the
/// portal refusing the password itself — changed at the portal, or an account
/// revoked — which nothing on the phone can fix.
final class SyncSignedOut extends SyncOutcome {
  const SyncSignedOut();
}

/// Everything the app reads.
///
/// There is one implementation, the portal, and the app only ever talks to this
/// interface — so a test can hand the screens a semester it made up without
/// anything above `lib/data/` knowing the difference.
abstract interface class UnifyRepository {
  /// Who is signed in on this device, from storage. Null when nobody is.
  Future<StudentProfile?> signedIn();

  /// Signs in against the portal and remembers the session.
  ///
  /// With [staySignedIn] on, the password is kept beside the token in the
  /// Android keystore so that a token the portal has expired can be replaced
  /// without the student finding out. With it off, only the token is kept and
  /// an expired one sends them back here.
  Future<SignInResult> signIn({
    required String username,
    required String password,
    required bool staySignedIn,
  });

  /// What is already on this device, without touching the network.
  ///
  /// The house style asks the app to render from cache immediately and sync behind
  /// it. Null when this device has never synced — a first sign-in, where
  /// waiting is the only honest thing to do.
  Future<StudentSnapshot?> cached();

  /// Fetches the semester again, works out what changed, and caches it.
  ///
  /// [force] is a student asking for it by hand — a pull-to-refresh. Without
  /// it the call is a floor rather than a promise: opening the app does not
  /// touch the portal when what is on the phone is still fresh. See
  /// `SyncPolicy` for every number involved.
  Future<SyncOutcome> sync({bool force});

  /// The marks and the GPA.
  ///
  /// [Grades.unavailable] when the portal has no such call, which is where
  /// things stand — the card says so rather than showing an empty list of
  /// someone's results.
  Future<GradeBook> grades();

  /// The study plan: every semester of the degree, and the GPA worked
  /// out from the courses that have finished.
  Future<StudyPlan> curriculum();

  /// Forget that the marks endpoints ever answered 404.
  ///
  /// A pull-to-refresh is a student saying *try now*, and holding a call
  /// back against an explicit gesture — because the app decided hours ago
  /// that the endpoint was absent — is the app arguing with the person
  /// using it. The next [grades] or [curriculum] goes out whatever the
  /// memory says.
  Future<void> retryMarks();

  /// What the university has published for students to read.
  ///
  /// [Announcements.unavailable] when the portal has no such call, which is
  /// where things stand — the Updates tab says so rather than showing an empty
  /// list that reads as silence.
  Future<Announcements> announcements();

  /// The student's own photo, from the cache if it is there and from the portal
  /// if it is not. Null when they have none, or when it could not be fetched —
  /// the screen then draws their initials, which is not an error state.
  Future<Uint8List?> photo();

  /// Forgets the student: the token, the password, the cached semester and the
  /// photo.
  Future<void> signOut();

  /// When the data last came from the portal, or null if it never has.
  DateTime? get lastSyncedAt;

  /// True when the most recent attempt failed and what is being served is the
  /// cached copy.
  bool get isOffline;
}
