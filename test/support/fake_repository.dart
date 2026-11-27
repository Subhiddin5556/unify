import 'dart:async';
import 'dart:typed_data';

import 'package:unify/data/repository.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/schedule_diff.dart';
import 'package:unify/domain/timetable_data.dart';

/// A repository that returns exactly what a test hands it.
///
/// The demo data generates itself relative to "now", which is right for the app
/// and awkward for a test that wants to pin an empty day or a specific mark.
/// This takes the data as given.
class FakeRepository implements UnifyRepository {
  FakeRepository({
    required this.data,
    this.student = const StudentProfile(
      username: '210145',
      name: 'Shahzod Karimov',
      group: 'CS-2A',
    ),
    this.changes = const <ScheduleChange>[],
    this.outcome,
    this.isSignedIn = true,
    this.offline = false,
  });

  final TimetableData data;
  final StudentProfile student;
  final List<ScheduleChange> changes;

  /// What `sync()` should answer. Defaults to a successful sync of [data].
  final SyncOutcome? outcome;

  bool isSignedIn;
  final bool offline;

  /// What a relaunch would find on disk. Null means a first sign-in.
  StudentSnapshot? warm;

  int syncs = 0;
  bool signedOut = false;
  String? lastUsername;

  /// Whether the last sign-in asked to be remembered.
  bool? lastStaySignedIn;

  /// What a test hands back as the student's photo. Null is the common case.
  Uint8List? photoBytes;

  /// What the portal has published. Unavailable is today's reality.
  Announcements posts = Announcements.unavailable;

  /// The marks. Unavailable is today's reality here too.
  GradeBook marks = GradeBook.unavailable;

  StudyPlan plan = StudyPlan.unavailable;

  StudentSnapshot get snapshot => StudentSnapshot(
    student: student,
    data: data,
    syncedAt: DateTime(2026, 10, 5, 9),
    changes: changes,
  );

  @override
  Future<StudentProfile?> signedIn() async => isSignedIn ? student : null;

  /// What `signIn` should answer, whatever it is handed.
  ///
  /// Null keeps the shorthand below: the password `'wrong'` is refused and
  /// anything else is accepted. Set it to drive the outcomes a phone can
  /// produce and a fake otherwise cannot — an unknown username, an
  /// unreachable portal, a keystore that will not have it.
  SignInResult? signInResult;

  /// How long `signIn` takes to answer. For watching the button spin.
  Duration signInDelay = Duration.zero;

  /// When true, `signIn` never answers at all.
  ///
  /// The shape of the failure no layer can rule out: a platform channel that
  /// goes quiet. The sign-in screen's watchdog is the only thing standing
  /// between it and a button that spins until the app is killed, so there has
  /// to be a way to produce it.
  bool signInHangs = false;

  /// How many times `signIn` has been called. Double-tap protection.
  int signIns = 0;

  @override
  Future<SignInResult> signIn({
    required String username,
    required String password,
    required bool staySignedIn,
  }) async {
    signIns++;
    lastUsername = username;
    lastStaySignedIn = staySignedIn;
    if (signInHangs) {
      return Completer<SignInResult>().future;
    }
    if (signInDelay > Duration.zero) {
      await Future<void>.delayed(signInDelay);
    }
    final SignInResult? forced = signInResult;
    if (forced != null) {
      if (forced is SignedIn) {
        isSignedIn = true;
      }
      return forced;
    }
    if (password == 'wrong') {
      return const SignInRejected();
    }
    isSignedIn = true;
    return SignedIn(student);
  }

  @override
  Future<StudentSnapshot?> cached() async => warm;

  @override
  Future<SyncOutcome> sync({bool force = false}) async {
    syncs++;
    return outcome ?? Synced(snapshot);
  }

  @override
  Future<Announcements> announcements() async => posts;

  @override
  Future<GradeBook> grades() async => marks;

  @override
  Future<StudyPlan> curriculum() async => plan;

  @override
  Future<void> retryMarks() async {}

  @override
  Future<Uint8List?> photo() async => photoBytes;

  @override
  Future<void> signOut() async {
    signedOut = true;
    isSignedIn = false;
  }

  @override
  DateTime? get lastSyncedAt => DateTime(2026, 10, 5, 9);

  @override
  bool get isOffline => offline;
}
