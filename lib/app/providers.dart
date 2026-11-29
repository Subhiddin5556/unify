import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_release_store.dart';
import '../data/missing_endpoints.dart';
import '../data/notification_preferences.dart';
import '../data/portal/portal_repository.dart';
import '../data/repository.dart';
import '../data/session.dart';
import '../domain/app_update.dart';
import '../domain/models.dart';
import '../domain/schedule_diff.dart';
import '../domain/timetable_data.dart';
import '../services/notifications/notification_service.dart';
import '../services/notifications/reminder_scheduler.dart';
import 'bootstrap.dart';
import 'config.dart';

/// The app's "now". Everything that needs the time reads this rather than
/// `DateTime.now` directly, so a test can stop the clock in one place and every
/// screen agrees about what time it is.
final Provider<DateTime Function()> nowProvider = Provider<DateTime Function()>(
  (Ref ref) => DateTime.now,
);

/// What `bootstrap()` built. Overridden in `main()` before the first frame.
final Provider<UnifyServices> servicesProvider = Provider<UnifyServices>(
  (Ref ref) => throw StateError(
    'servicesProvider must be overridden with the result of bootstrap()',
  ),
);

/// Whether the keystore already held a session when the app started.
///
/// `bootstrap()` answers this before the first frame and `main()` overrides
/// the provider with it; the router reads it for the frame or two before
/// [sessionProvider] has a verdict of its own.
///
/// **A provider of its own rather than a field on [servicesProvider]**, and
/// the reason is a bug this caused: `servicesProvider` throws when nothing
/// has called `bootstrap()`, which is every widget test. Reading it from
/// inside `redirect` turned that throw into a redirect that threw, which
/// go_router answered by redirecting again — a stack overflow that failed
/// forty-one tests. False is the honest default for anything that never
/// booted, and it cannot throw.
final Provider<bool> signedInAtLaunchProvider = Provider<bool>(
  (Ref ref) => false,
);

/// Which portal calls have answered "no such thing", so the app stops asking
/// for them on every launch. See [MissingEndpoints].
final Provider<MissingEndpoints> missingEndpointsProvider =
    Provider<MissingEndpoints>(
      (Ref ref) => StoredMissingEndpoints(SharedPreferencesAsync()),
    );

/// Where data comes from: the university portal, and nothing else.
///
/// A build with no API key still has a repository — every call simply fails the
/// way an unreachable portal does, and the sign-in screen says so.
final Provider<UnifyRepository> repositoryProvider = Provider<UnifyRepository>((
  Ref ref,
) {
  final UnifyServices services = ref.watch(servicesProvider);
  return PortalRepository(
    services.api,
    services.credentials,
    services.cache,
    services.photos,
    now: ref.watch(nowProvider),
    missing: ref.watch(missingEndpointsProvider),
    releases: ref.watch(appReleaseStoreProvider),
  );
});

/// What the portal last said about the app itself.
final Provider<AppReleaseStore> appReleaseStoreProvider =
    Provider<AppReleaseStore>(
      (Ref ref) => StoredAppReleaseStore(SharedPreferencesAsync()),
    );

/// Which store this copy came from, so the gate can offer the right link.
final Provider<AppStore> appStoreProvider = Provider<AppStore>(
  (Ref ref) => switch (defaultTargetPlatform) {
    TargetPlatform.android => AppStore.android,
    TargetPlatform.iOS => AppStore.ios,
    _ => AppStore.other,
  },
);

/// Where this build stands against what the portal has published, and what to
/// do about it.
@immutable
final class AppUpdate {
  const AppUpdate({
    this.standing = UpdateStanding.current,
    this.release = AppRelease.none,
    this.dismissed,
  });

  final UpdateStanding standing;
  final AppRelease release;

  /// The newest version the student has already waved away.
  final String? dismissed;

  /// Nothing works until they update.
  bool get isBlocking => standing == UpdateStanding.tooOld;

  /// There is something newer and they have not been told about this one yet.
  bool get isWorthOffering =>
      standing == UpdateStanding.newer &&
      release.latest != null &&
      release.latest != dismissed;
}

/// Read after every sync, because the floor arrives with the timetable.
///
/// Watches [studentContextProvider] for exactly that reason and for no other:
/// it is the thing that completes when a sync has landed. A signed-out phone
/// still resolves this — the stored answer is what blocks an old build that
/// has not signed in yet.
final FutureProvider<AppUpdate> appUpdateProvider = FutureProvider<AppUpdate>((
  Ref ref,
) async {
  ref.watch(studentContextProvider);
  final AppReleaseStore store = ref.watch(appReleaseStoreProvider);
  final AppRelease release = await store.read();
  return AppUpdate(
    standing: standingOf(release: release, version: UnifyConfig.version),
    release: release,
    dismissed: await store.dismissed(),
  );
});

/// A screen something outside the app has asked to be shown.
///
/// A *request* rather than a state, which is what the token is for: tapping a
/// home screen widget twice is two asks, and the second one has to land even
/// though it names the same tab as the first.
@immutable
final class TabRequest {
  const TabRequest({required this.tab, required this.token});

  final int tab;

  /// Changes on every ask. Without it two identical requests compare equal,
  /// nothing notifies, and the second tap does nothing at all.
  final int token;

  @override
  bool operator ==(Object other) =>
      other is TabRequest && other.tab == tab && other.token == token;

  @override
  int get hashCode => Object.hash(tab, token);

  @override
  String toString() => 'TabRequest(tab: $tab, token: $token)';
}

/// Which tab a home screen widget has asked for.
///
/// `StudentShell` owns which tab is showing, and it has to: the four screens
/// live in an `IndexedStack` so that each keeps its own scroll position, which
/// is not something a route can hold.
///
/// So an ask from outside cannot be a navigation, and this is the bug that
/// taught us: after the first widget tap the router sits at
/// `/schedule/today` and never leaves. A second tap goes to the location it
/// is already at — no location change, no new page, the same shell `State` —
/// and the student is left on whichever tab they had wandered off to. The
/// route is right and does nothing.
///
/// This is the same shape the notification taps already use: something outside
/// reaches into the shell, rather than steering the router and hoping.
class TabRequestNotifier extends Notifier<TabRequest?> {
  @override
  TabRequest? build() => null;

  int _asks = 0;

  void ask(int tab) => state = TabRequest(tab: tab, token: ++_asks);
}

final NotifierProvider<TabRequestNotifier, TabRequest?> tabRequestProvider =
    NotifierProvider<TabRequestNotifier, TabRequest?>(TabRequestNotifier.new);

/// Who is signed in, and the two things a student can do about it.
class SessionNotifier extends AsyncNotifier<Session> {
  @override
  Future<Session> build() async {
    final StudentProfile? student = await ref
        .read(repositoryProvider)
        .signedIn();
    return Session(student: student);
  }

  /// Checks the typed details against the portal.
  ///
  /// [staySignedIn] decides whether the password is kept beside the token, so
  /// that the app can replace an expired token by itself instead of sending
  /// the student back to the sign-in screen.
  Future<SignInResult> signIn({
    required String username,
    required String password,
    required bool staySignedIn,
  }) async {
    final SignInResult result = await ref
        .read(repositoryProvider)
        .signIn(
          username: username,
          password: password,
          staySignedIn: staySignedIn,
        );
    if (result case SignedIn(student: final StudentProfile student)) {
      state = AsyncData<Session>(Session(student: student));
    }
    return result;
  }

  /// Forgets the student and everything of theirs on this phone.
  Future<void> signOut() async {
    try {
      await ref.read(repositoryProvider).signOut();
      // What has already been announced. The repository cannot reach these —
      // they belong to the notification side — and leaving them behind is
      // not merely untidy: they are keyed to no student, so the next person
      // to sign in on this phone is compared against them. See
      // [MarksToldStore.clear].
      await ref.read(marksToldStoreProvider).clear();
      await ref.read(changesToldStoreProvider).clear();
    } on Object {
      // Deliberately quiet, and deliberately not rethrown. Everything above
      // is a deletion; none of it is a reason to leave somebody signed in.
    } finally {
      // The line that actually signs them out, and it runs whatever happened
      // above. A student who wants to be out of this app gets out of it.
      state = const AsyncData<Session>(Session.empty);
    }
  }

  /// The portal has stopped accepting this device. Same end state as signing
  /// out, without the student having asked for it.
  void endSession() => state = const AsyncData<Session>(Session.empty);
}

final AsyncNotifierProvider<SessionNotifier, Session> sessionProvider =
    AsyncNotifierProvider<SessionNotifier, Session>(SessionNotifier.new);

/// Everything a student screen needs to render any date.
///
/// Screens watch this once and then call `resolveDay` for whatever date they
/// are showing, which keeps the resolver the single source of truth.
@immutable
final class StudentContext {
  const StudentContext({
    required this.student,
    required this.data,
    this.changes = const <ScheduleChange>[],
    this.isOffline = false,
    this.syncedAt,
  });

  final StudentProfile student;
  final TimetableData data;

  /// What the last sync changed, while the days it affects are still ahead.
  final List<ScheduleChange> changes;

  /// True when this came from the cache because the portal was unreachable.
  final bool isOffline;

  /// When the data was last known to be true. Null if it never has been.
  final DateTime? syncedAt;
}

/// The signed-in student's semester — from disk first, then from the portal.
///
/// "render from cache immediately, sync behind it". A stream,
/// because there are two answers: the one that is already here, and the one
/// that is correct. The first frame paints from the cache; the sync replaces it
/// a moment later.
final StreamProvider<StudentContext?> studentContextProvider =
    StreamProvider<StudentContext?>((Ref ref) async* {
      final Session session = await ref.watch(sessionProvider.future);
      if (!session.isSignedIn) {
        yield null;
        return;
      }
      final UnifyRepository repository = ref.watch(repositoryProvider);

      // Whatever this device already knows. Marked as not-yet-synced rather
      // than offline: the sync below has not failed, it has not finished.
      final StudentSnapshot? warm = await repository.cached();
      if (warm != null) {
        yield _contextOf(warm, isOffline: false);
      }

      final SyncOutcome outcome = await repository.sync();
      switch (outcome) {
        case Synced(snapshot: final StudentSnapshot fresh):
          yield _contextOf(fresh, isOffline: false);
        case SyncOffline():
          if (warm != null) {
            yield _contextOf(warm, isOffline: true);
          } else {
            // Nothing cached and nothing reachable is the one case where there
            // is genuinely nothing to show.
            yield null;
          }
        case SyncSignedOut():
          // The portal no longer accepts this device. Telling the session
          // sends the router back to sign-in, where the student can fix it.
          ref.read(sessionProvider.notifier).endSession();
          yield null;
      }
    });

StudentContext _contextOf(
  StudentSnapshot snapshot, {
  required bool isOffline,
}) => StudentContext(
  student: snapshot.student,
  data: snapshot.data,
  changes: snapshot.changes,
  isOffline: isOffline,
  syncedAt: snapshot.syncedAt,
);

/// This semester's marks. Re-read on a pull-to-refresh.
final FutureProvider<GradeBook> gradesProvider = FutureProvider<GradeBook>((
  Ref ref,
) async {
  final Session session = await ref.watch(sessionProvider.future);
  if (!session.isSignedIn) {
    return GradeBook.unavailable;
  }
  return ref.watch(repositoryProvider).grades();
});

/// The study plan, and the GPA worked out from it.
///
/// A separate call from [gradesProvider] because it is a separate endpoint
/// and a slower-moving one: the mark book changes within a semester, the
/// plan changes between them.
final FutureProvider<StudyPlan> studyPlanProvider = FutureProvider<StudyPlan>((
  Ref ref,
) async {
  final Session session = await ref.watch(sessionProvider.future);
  if (!session.isSignedIn) {
    return StudyPlan.unavailable;
  }
  return ref.watch(repositoryProvider).curriculum();
});

/// What the university has published. Re-read on a pull-to-refresh.
final FutureProvider<Announcements> announcementsProvider =
    FutureProvider<Announcements>((Ref ref) async {
      final Session session = await ref.watch(sessionProvider.future);
      if (!session.isSignedIn) {
        return Announcements.unavailable;
      }
      return ref.watch(repositoryProvider).announcements();
    });

/// The student's own photo. Null while it loads, and null for good when they
/// have none — Profile draws their initials instead.
final FutureProvider<Uint8List?> studentPhotoProvider =
    FutureProvider<Uint8List?>((Ref ref) async {
      final Session session = await ref.watch(sessionProvider.future);
      if (!session.isSignedIn) {
        return null;
      }
      return ref.watch(repositoryProvider).photo();
    });

final Provider<NotificationPrefsStore> notificationPrefsStoreProvider =
    Provider<NotificationPrefsStore>(
      (Ref ref) => NotificationPrefsStore(SharedPreferencesAsync()),
    );

/// Where the keys of already-announced timetable changes are kept.
///
/// Here rather than beside `ReminderSync`, which is the only thing that
/// writes to it, because signing out has to be able to empty it too.
final Provider<ChangesToldStore> changesToldStoreProvider =
    Provider<ChangesToldStore>(
      (Ref ref) => ChangesToldStore(SharedPreferencesAsync()),
    );

/// The same, for marks. Written by the Grades screen when it shows a mark
/// and by the background check when it announces one.
final Provider<MarksToldStore> marksToldStoreProvider =
    Provider<MarksToldStore>(
      (Ref ref) => MarksToldStore(SharedPreferencesAsync()),
    );

/// What the student has asked to be told, and when.
class NotificationPrefsNotifier extends AsyncNotifier<NotificationPrefs> {
  @override
  Future<NotificationPrefs> build() =>
      ref.read(notificationPrefsStoreProvider).load();

  /// Not named `update` — [AsyncNotifier] already defines that.
  Future<void> _save(NotificationPrefs next) async {
    await ref.read(notificationPrefsStoreProvider).save(next);
    state = AsyncData<NotificationPrefs>(next);
  }

  Future<void> setDailySummary({required bool enabled}) async => _save(
    (state.value ?? NotificationPrefs.defaults).copyWith(dailySummary: enabled),
  );

  Future<void> setSummaryTime(LocalTime time) async => _save(
    (state.value ?? NotificationPrefs.defaults).copyWith(summaryTime: time),
  );

  Future<void> setBeforeClass({required bool enabled}) async => _save(
    (state.value ?? NotificationPrefs.defaults).copyWith(beforeClass: enabled),
  );

  Future<void> setMinutesBefore(int minutes) async => _save(
    (state.value ?? NotificationPrefs.defaults).copyWith(
      minutesBefore: minutes,
    ),
  );

  Future<void> setNewMarks({required bool enabled}) async => _save(
    (state.value ?? NotificationPrefs.defaults).copyWith(newMarks: enabled),
  );
}

final AsyncNotifierProvider<NotificationPrefsNotifier, NotificationPrefs>
notificationPrefsProvider =
    AsyncNotifierProvider<NotificationPrefsNotifier, NotificationPrefs>(
      NotificationPrefsNotifier.new,
    );

/// Local notifications. One instance for the life of the app.
final Provider<NotificationService> notificationServiceProvider =
    Provider<NotificationService>((Ref ref) => NotificationService());

final Provider<ReminderScheduler> reminderSchedulerProvider =
    Provider<ReminderScheduler>(
      (Ref ref) => ReminderScheduler(ref.watch(notificationServiceProvider)),
    );
