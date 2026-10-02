import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../data/cache/timetable_cache.dart';
import '../../data/cache/timetable_codec.dart';
import '../../data/notification_preferences.dart';
import '../../data/preferences_session_store.dart';
import '../../data/session.dart';
import '../../l10n/app_localizations.dart';
import '../notifications/notification_service.dart';
import '../notifications/reminder_scheduler.dart';

/// The name Android knows the periodic task by.
const String kSyncTaskName = 'unify.sync';

/// Roughly every six hours, as readme §9 asks.
///
/// Android treats this as a floor, not a promise — it batches work to save
/// battery — which is exactly why reminders are planned a whole week ahead
/// rather than relying on this running on time.
const Duration kSyncInterval = Duration(hours: 6);

/// The entry point Android calls in its own isolate.
///
/// It must be a top-level function and must carry the `vm:entry-point` pragma,
/// or the compiler strips it from a release build and the task silently never
/// runs.
@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((String task, Map<String, dynamic>? input) async {
    if (task != kSyncTaskName) {
      return true;
    }
    try {
      await _replanFromCache();
    } on Object {
      // Returning false asks Android to retry, which for this is pointless:
      // the next scheduled run will do the same work.
    }
    return true;
  });
}

/// Re-plans the next seven days from whatever was last synced.
///
/// Deliberately offline: this runs on a timer, often on a bad connection, and
/// its real job is to roll the seven-day window forward rather than to fetch.
/// The app itself refreshes from the server whenever it is opened or resumed.
Future<void> _replanFromCache() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SessionStore sessions = PreferencesSessionStore(
    SharedPreferencesAsync(),
  );
  final Session session = await sessions.load();
  final String? courseId = session.courseId;
  if (courseId == null) {
    return;
  }

  final HiveTimetableCache cache = await HiveTimetableCache.open();
  final CachedTimetable? cached = await cache.read(courseId);
  if (cached == null) {
    return;
  }

  final NotificationPrefs prefs = await NotificationPrefsStore(
    SharedPreferencesAsync(),
  ).load();

  // There is no widget tree here, so the words come from the generated
  // localisations directly rather than from a BuildContext.
  final L l10n = await L.delegate.load(const Locale('en'));

  final NotificationService notifications = NotificationService();
  await notifications.initialise(l10n);

  await ReminderScheduler(notifications).reschedule(
    course: cached.course,
    subgroup: session.subgroup,
    data: cached.data,
    prefs: prefs,
    now: DateTime.now(),
    l10n: l10n,
  );
}

/// Registers the periodic task. Safe to call on every start.
Future<void> startBackgroundSync() async {
  try {
    await Workmanager().initialize(backgroundSyncDispatcher);
    await Workmanager().registerPeriodicTask(
      kSyncTaskName,
      kSyncTaskName,
      frequency: kSyncInterval,
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(
        // No network needed: the work is re-planning from the cache.
        networkType: NetworkType.notRequired,
      ),
    );
  } on Object {
    // A device that refuses background work still gets reminders; they are
    // simply re-planned the next time the app is opened.
  }
}
