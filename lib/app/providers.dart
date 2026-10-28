import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/missing_endpoints.dart';
import '../data/notification_preferences.dart';
import '../data/portal/portal_repository.dart';
import '../data/repository.dart';
import '../data/session.dart';
import '../domain/models.dart';
import '../domain/schedule_diff.dart';
import '../domain/timetable_data.dart';
import '../services/notifications/notification_service.dart';
import '../services/notifications/reminder_scheduler.dart';
import 'bootstrap.dart';

/// The app's "now". Everything that needs the time reads this rather than
/// `DateTime.now` directly, so a test can stop the clock in one place and every
/// screen agrees about what time it is.
final Provider<DateTime Function()> nowProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// What `bootstrap()` built. Overridden in `main()` before the first frame.
final Provider<UnifyServices> servicesProvider = Provider<UnifyServices>(
  (Ref ref) => throw StateError(
    'servicesProvider must be overridden with the result of bootstrap()',
  ),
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
  );
});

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
    await ref.read(repositoryProvider).signOut();
    state = const AsyncData<Session>(Session.empty);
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
/// `docs/architecture.md`: "render from cache immediately, sync behind it". A stream,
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

StudentContext _contextOf(StudentSnapshot snapshot, {required bool isOffline}) =>
    StudentContext(
      student: snapshot.student,
      data: snapshot.data,
      changes: snapshot.changes,
      isOffline: isOffline,
      syncedAt: snapshot.syncedAt,
    );

/// The marks and the GPA. Re-read on a pull-to-refresh.
final FutureProvider<Grades> gradesProvider = FutureProvider<Grades>((
  Ref ref,
) async {
  final Session session = await ref.watch(sessionProvider.future);
  if (!session.isSignedIn) {
    return Grades.unavailable;
  }
  return ref.watch(repositoryProvider).grades();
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
