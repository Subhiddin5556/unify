import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../data/cache/timetable_cache.dart';
import '../../data/notification_preferences.dart';
import '../../data/repository.dart';
import '../../l10n/app_localizations.dart';
import '../notifications/notification_service.dart';
import '../notifications/reminder_scheduler.dart';
import '../widget/widget_bridge.dart';

/// The name Android knows the periodic task by.
const String kSyncTaskName = 'unify.sync';

/// Roughly every six hours, as `docs/architecture.md` asks.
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
/// The app itself refreshes from the server when it is opened and the cache
/// has gone stale, or whenever a student pulls to refresh — see `SyncPolicy`.
Future<void> _replanFromCache() async {
  WidgetsFlutterBinding.ensureInitialized();

  final HiveTimetableCache cache = await HiveTimetableCache.open();
  final StudentSnapshot? cached = await cache.readLatest();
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

  final DateTime now = DateTime.now();

  await ReminderScheduler(notifications).reschedule(
    data: cached.data,
    prefs: prefs,
    now: now,
    l10n: l10n,
  );

  // And the home screen widgets, which are the other thing holding a window
  // on the week. They keep working without this — they are given seven days
  // of lessons and read the clock themselves — but this is what rolls that
  // window forward on a phone whose owner has not opened the app since
  // Friday, and what drops the lessons already behind them.
  //
  // 'en' because there is no `BuildContext` out here to ask, which is the same
  // locale the words above were loaded in.
  await const WidgetBridge().publish(
    widgetSnapshotFor(
      data: cached.data,
      now: now,
      l10n: l10n,
      locale: 'en',
    ),
  );
}

/// Registers the periodic task. Safe to call on every start.
///
/// **On iOS the identifier has to be registered natively as well**, during
/// `application(_:didFinishLaunchingWithOptions:)`, which
/// `ios/Runner/AppDelegate.swift` does. iOS will only accept a submitted
/// `BGTaskScheduler` request for an identifier whose launch handler is already
/// registered, and it raises an Objective-C exception when it is not — one no
/// Dart `catch` and no Swift `do/catch` inside the plugin can intercept, so
/// the app dies on a real phone the first time this function runs. Three
/// places have to agree on [kSyncTaskName]: here, `AppDelegate.swift`, and
/// `BGTaskSchedulerPermittedIdentifiers` in `Info.plist`.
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
    // Deliberately everything, not just PlatformException. A device that
    // refuses background work still gets reminders — they are re-planned the
    // next time the app is opened — so nothing here is worth failing a launch
    // over. The ordinary reasons to land here are all iOS: Background App
    // Refresh switched off, Low Power Mode, or the Simulator, which has no
    // BGTaskScheduler at all.
  }
}
