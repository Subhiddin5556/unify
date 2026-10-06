import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Only the client type is needed here; Supabase also exports a `Session`,
// which would collide with Unify's own.
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../data/admin_repository.dart';
import '../data/cache/timetable_codec.dart';
import '../data/demo/demo_admin_repository.dart';
import '../data/demo/demo_repository.dart';
import '../data/demo/demo_store.dart';
import '../data/notification_preferences.dart';
import '../data/preferences_session_store.dart';
import '../data/repository.dart';
import '../data/session.dart';
import '../data/supabase/supabase_admin_repository.dart';
import '../data/supabase/supabase_repository.dart';
import '../domain/models.dart';
import '../domain/timetable_data.dart';
import '../services/device_identity.dart';
import '../services/notifications/notification_service.dart';
import '../services/notifications/reminder_scheduler.dart';
import '../services/push/push_service.dart';
import 'bootstrap.dart';
import 'config.dart';

/// How far the demo clock is shifted from real time.
///
/// Readme §12: long-pressing the Today title lets the owner preview morning,
/// mid-class, evening, weekend and holiday states without waiting for them.
/// Outside demo mode this is always zero.
class ClockOffset extends Notifier<Duration> {
  @override
  Duration build() => Duration.zero;

  /// Pretends it is [target].
  void travelTo(DateTime target) => state = target.difference(DateTime.now());

  void reset() => state = Duration.zero;

  bool get isTravelling => state != Duration.zero;
}

final NotifierProvider<ClockOffset, Duration> clockOffsetProvider =
    NotifierProvider<ClockOffset, Duration>(ClockOffset.new);

/// The app's "now". Everything that needs the time reads this, never
/// `DateTime.now` directly, so time travel reaches every screen at once.
final Provider<DateTime Function()> nowProvider =
    Provider<DateTime Function()>((Ref ref) {
      final Duration offset = ref.watch(clockOffsetProvider);
      if (offset == Duration.zero) {
        return DateTime.now;
      }
      return () => DateTime.now().add(offset);
    });

/// What `bootstrap()` built. Overridden in `main()` before the first frame.
final Provider<UnifyServices> servicesProvider = Provider<UnifyServices>(
  (Ref ref) => throw StateError(
    'servicesProvider must be overridden with the result of bootstrap()',
  ),
);

/// Where data comes from.
///
/// Supabase when it is configured and reachable, the demo repository otherwise —
/// which is also what makes `--dart-define=UNIFY_DEMO=true` work with no setup
/// at all.
final Provider<UnifyRepository> repositoryProvider = Provider<UnifyRepository>((
  Ref ref,
) {
  final DateTime Function() now = ref.watch(nowProvider);
  final UnifyServices services = ref.watch(servicesProvider);
  final SupabaseClient? client = services.client;

  if (UnifyConfig.demo || client == null) {
    return DemoRepository(now: now, store: ref.watch(demoStoreProvider));
  }
  return SupabaseRepository(client, services.cache, now: now);
});

/// The demo university's mutable state.
///
/// Shared by the student and admin demo repositories, so an edit made in the
/// admin panel really does change what the student screens show. It outlives
/// rebuilds; only a different clock rebuilds it.
final Provider<DemoStore> demoStoreProvider = Provider<DemoStore>(
  (Ref ref) => DemoStore(now: ref.watch(nowProvider)),
);

/// The admin panel's write API. Null until admin mode is unlocked is not
/// modelled here — the panel is simply unreachable without it.
final Provider<AdminRepository> adminRepositoryProvider =
    Provider<AdminRepository>((Ref ref) {
      final UnifyServices services = ref.watch(servicesProvider);
      final SupabaseClient? client = services.client;

      if (UnifyConfig.demo || client == null) {
        return DemoAdminRepository(
          ref.watch(demoStoreProvider),
          now: ref.watch(nowProvider),
        );
      }
      return SupabaseAdminRepository(client);
    });

/// The dashboard's three numbers.
final FutureProvider<AdminStats> adminStatsProvider = FutureProvider<AdminStats>(
  (Ref ref) => ref.watch(adminRepositoryProvider).stats(),
);

/// Courses, with their join codes. Admin-only.
final FutureProvider<List<Course>> adminCoursesProvider =
    FutureProvider<List<Course>>(
      (Ref ref) => ref.watch(adminRepositoryProvider).courses(),
    );

/// Past publishes, newest first.
final FutureProvider<List<TimetableVersion>> adminVersionsProvider =
    FutureProvider<List<TimetableVersion>>(
      (Ref ref) => ref.watch(adminRepositoryProvider).versions(),
    );

/// The course the admin is currently working on.
class AdminCourseSelection extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? courseId) => state = courseId;
}

final NotifierProvider<AdminCourseSelection, String?> adminSelectedCourseProvider =
    NotifierProvider<AdminCourseSelection, String?>(AdminCourseSelection.new);

/// The timetable of the selected course, for the editor.
final FutureProvider<TimetableData?> adminTimetableProvider =
    FutureProvider<TimetableData?>((Ref ref) async {
      final String? courseId = ref.watch(adminSelectedCourseProvider);
      if (courseId == null) {
        return null;
      }
      return ref.watch(adminRepositoryProvider).timetableFor(courseId);
    });

/// Refreshes everything the admin panel shows after a write.
///
/// Takes a [WidgetRef] because every caller is a screen reacting to the admin
/// having just done something.
void invalidateAdminData(WidgetRef ref) {
  ref
    ..invalidate(adminStatsProvider)
    ..invalidate(adminCoursesProvider)
    ..invalidate(adminVersionsProvider)
    ..invalidate(adminTimetableProvider)
    ..invalidate(studentContextProvider)
    ..invalidate(updatesProvider);
}

/// Names this phone, so it counts once however often it rejoins.
final Provider<DeviceIdentity> deviceIdentityProvider = Provider<DeviceIdentity>(
  (Ref ref) => DeviceIdentity(),
);

final Provider<SessionStore> sessionStoreProvider = Provider<SessionStore>(
  (Ref ref) => PreferencesSessionStore(SharedPreferencesAsync()),
);

/// Which course this device joined, and whether admin mode is on.
class SessionNotifier extends AsyncNotifier<Session> {
  @override
  Future<Session> build() async {
    final Session stored = await ref.read(sessionStoreProvider).load();
    if (stored.isAdmin) {
      // Don't wait for the answer: the panel renders from the stored flag
      // immediately, exactly as it did before, and stands itself down a moment
      // later if the server has revoked it.
      unawaited(_revokeAdminIfServerSaysSo());
    }
    return stored;
  }

  /// Readme §6.1 promises that changing the admin code signs out every other
  /// admin device. That deleted the row but never reached the phone, which went
  /// on showing the panel while every write inside it failed with "admins
  /// only" — the worst of both, because it looks like it still works.
  ///
  /// Only a definite `false` revokes. Offline, or a failed call, leaves admin
  /// mode exactly where it was.
  Future<void> _revokeAdminIfServerSaysSo() async {
    try {
      final bool? stillAdmin = await ref
          .read(repositoryProvider)
          .isStillAdmin();
      if (stillAdmin == false) {
        final Session current = state.value ?? Session.empty;
        if (current.isAdmin) {
          await _update(current.copyWith(isAdmin: false));
        }
      }
    } on Object {
      // Reading the repository can fail outright — demo mode without a
      // backend, a test that never built one. Loading the session must not
      // depend on any of that: the stored flag stands.
    }
  }

  /// Checks a typed code and, if it matches, joins or unlocks.
  Future<RedeemResult> redeem(String code) async {
    // Asked for here rather than inside the repository so a refusal by the
    // platform costs nothing: both are null and the server counts per install,
    // exactly as it did before any of this.
    final DeviceIdentity identity = ref.read(deviceIdentityProvider);
    final RedeemResult result = await ref
        .read(repositoryProvider)
        .redeemCode(
          code,
          deviceHash: await identity.fingerprint(),
          deviceModel: await identity.model(),
        );

    switch (result) {
      case JoinedCourse(course: final Course course):
        await _update(
          Session(
            membership: Membership(
              courseId: course.id,
              joinedAt: ref.read(nowProvider)(),
            ),
            isAdmin: state.value?.isAdmin ?? false,
          ),
        );
      case UnlockedAdmin():
        await _update((state.value ?? Session.empty).copyWith(isAdmin: true));
      case CodeRejected():
        break;
    }
    return result;
  }

  Future<void> chooseSubgroup(int subgroup) async {
    final Session current = state.value ?? Session.empty;
    final Membership? membership = current.membership;
    if (membership == null) {
      return;
    }
    await _update(
      current.copyWith(membership: membership.copyWith(subgroup: subgroup)),
    );
  }

  /// Leaves the course. Admin mode, if on, is unaffected.
  Future<void> leaveCourse() async {
    final Session current = state.value ?? Session.empty;
    final String? courseId = current.courseId;
    if (courseId != null) {
      await ref.read(repositoryProvider).leaveCourse(courseId);
    }
    await _update(current.copyWith(clearMembership: true));
  }

  Future<void> exitAdminMode() async {
    // Tell the server first, then forget it locally. The device keeps the same
    // anonymous identity for its whole life, so without this the row granting
    // admin outlives every exit and re-entry — logging out changed nothing
    // that anyone but this phone could see.
    try {
      await ref.read(repositoryProvider).giveUpAdmin();
    } on Object {
      // Exiting is the user's decision; a backend that cannot be reached does
      // not get a veto over it.
    }
    await _update((state.value ?? Session.empty).copyWith(isAdmin: false));
  }

  Future<void> _update(Session session) async {
    await ref.read(sessionStoreProvider).save(session);
    state = AsyncData<Session>(session);
  }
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
    required this.course,
    required this.subgroup,
    required this.data,
    this.isOffline = false,
    this.syncedAt,
  });

  final Course course;
  final int subgroup;
  final TimetableData data;

  /// True when this came from the cache because the server was unreachable.
  final bool isOffline;

  /// When the data was last known to be true. Null if it never has been.
  final DateTime? syncedAt;
}

/// Null when this device hasn't joined a course yet.
/// The joined course and its timetable — from disk first, then from the server.
///
/// Readme §10: "render from cache immediately, sync behind it". This used to be
/// a FutureProvider that awaited the network before emitting anything, with the
/// cache reached only when that threw. So every relaunch showed a spinner for a
/// round trip while last night's timetable sat on disk, and the offline-first
/// promise only held when the device was actually offline.
///
/// A stream instead, because there are two answers: the one that is already
/// here, and the one that is correct. The first frame paints from the cache;
/// the fetch replaces it a moment later, and nothing flickers in between
/// because the course and its lessons arrive together.
final StreamProvider<StudentContext?> studentContextProvider =
    StreamProvider<StudentContext?>((Ref ref) async* {
      final Session session = await ref.watch(sessionProvider.future);
      final String? courseId = session.courseId;
      if (courseId == null) {
        yield null;
        return;
      }
      final UnifyRepository repository = ref.watch(repositoryProvider);

      // Whatever this device already knows. Marked as not-yet-synced rather
      // than offline: the fetch below has not failed, it has not finished.
      final CachedTimetable? warm = await repository.cached(courseId);
      if (warm != null) {
        yield StudentContext(
          course: warm.course,
          subgroup: session.subgroup,
          data: warm.data,
          syncedAt: warm.syncedAt,
        );
      }

      final Course? course = await repository.course(courseId);
      if (course == null) {
        // Nothing from the server and nothing on disk is the only case where
        // there is genuinely nothing to show.
        if (warm == null) {
          yield null;
        }
        return;
      }
      final TimetableData data = await repository.timetable(courseId);
      yield StudentContext(
        course: course,
        subgroup: session.subgroup,
        data: data,
        // Read after the fetch: the repository sets these as a side effect of
        // deciding whether it could reach the server.
        isOffline: repository.isOffline,
        syncedAt: repository.lastSyncedAt,
      );
    });

final Provider<UpdatesSeenStore> updatesSeenStoreProvider =
    Provider<UpdatesSeenStore>(
      (Ref ref) => UpdatesSeenStore(SharedPreferencesAsync()),
    );

/// When the feed was last opened. Null means never.
class UpdatesSeen extends AsyncNotifier<DateTime?> {
  @override
  Future<DateTime?> build() => ref.read(updatesSeenStoreProvider).load();

  /// Called when the Updates tab is opened: everything there has now been seen.
  Future<void> markSeen(DateTime at) async {
    await ref.read(updatesSeenStoreProvider).save(at);
    state = AsyncData<DateTime?>(at);
  }
}

final AsyncNotifierProvider<UpdatesSeen, DateTime?> updatesSeenProvider =
    AsyncNotifierProvider<UpdatesSeen, DateTime?>(UpdatesSeen.new);

/// The Updates feed for the joined course, with unread items marked.
/// The Updates feed — from disk first, then from the server.
///
/// Same shape as [studentContextProvider], and for the same reason. This went
/// straight to the network and showed nothing until it answered, which is why
/// Updates was the slowest screen in the app while Today was instant: the
/// cache already held this feed and nothing was reading it.
final StreamProvider<List<UpdateItem>> updatesProvider =
    StreamProvider<List<UpdateItem>>((Ref ref) async* {
      final Session session = await ref.watch(sessionProvider.future);
      final String? courseId = session.courseId;
      if (courseId == null) {
        yield const <UpdateItem>[];
        return;
      }
      final UnifyRepository repository = ref.watch(repositoryProvider);

      // Unread is "newer than the last time the feed was open" — no per-item
      // state to keep in step, and nothing to sync.
      //
      // Read without awaiting the future: if the stored timestamp cannot be
      // loaded, the dots are wrong, and that is all. Awaiting it would make a
      // storage failure hide the entire feed, which is the one thing this
      // screen must never do.
      final DateTime? seen = ref.watch(updatesSeenProvider).value;
      // Never opened: everything is new, but marking a whole backlog unread on
      // first run is a wall of dots. Only the last day counts.
      final DateTime cutoff =
          seen ?? ref.read(nowProvider)().subtract(const Duration(days: 1));

      List<UpdateItem> marked(List<UpdateItem> items) => items
          .map(
            (UpdateItem item) =>
                item.copyWith(unread: item.createdAt.isAfter(cutoff)),
          )
          .toList(growable: false);

      final CachedTimetable? warm = await repository.cached(courseId);
      if (warm != null) {
        yield marked(warm.updates);
      }

      yield marked(await repository.updates(courseId));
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


/// Firebase Cloud Messaging, or a quiet no-op when it is not configured.
final Provider<PushService> pushServiceProvider = Provider<PushService>(
  (Ref ref) => PushService(),
);
