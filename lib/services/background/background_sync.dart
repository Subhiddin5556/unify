import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../data/cache/timetable_cache.dart';
import '../../data/notification_preferences.dart';
import '../../data/portal/portal_api.dart';
import '../../data/portal/portal_client.dart';
import '../../data/portal/portal_credentials.dart';
import '../../data/repository.dart';
import '../../domain/models.dart';
import '../../features/profile/grades_cards.dart' show formatMark;
import '../../l10n/app_localizations.dart';
import '../marks/mark_alerts.dart';
import '../marks/mark_check.dart';
import '../notifications/notification_channels.dart';
import '../notifications/notification_service.dart';
import '../notifications/reminder_scheduler.dart';
import '../widget/widget_bridge.dart';

/// The name Android knows the periodic task by.
const String kSyncTaskName = 'unify.sync';

/// Roughly every six hours, as the house style asks.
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
    try {
      await _checkForNewMarks();
    } on Object {
      // Separately caught: a portal that is down must not stop the
      // reminders being re-planned, which is the job this task exists for.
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

  await ReminderScheduler(notifications)
      .reschedule(data: cached.data, prefs: prefs, now: now, l10n: l10n);

  // And the home screen widgets, which are the other thing holding a window
  // on the week. They keep working without this — they are given seven days
  // of lessons and read the clock themselves — but this is what rolls that
  // window forward on a phone whose owner has not opened the app since
  // Friday, and what drops the lessons already behind them.
  //
  // 'en' because there is no `BuildContext` out here to ask, which is the same
  // locale the words above were loaded in.
  await const WidgetBridge().publish(
    widgetSnapshotFor(data: cached.data, now: now, l10n: l10n, locale: 'en'),
  );
}

/// Fetches the mark book and announces anything newly graded.
///
/// The only part of this task that goes to the network. It is here because
/// a mark is the one thing in this app that is news: a student otherwise
/// refreshes the portal for three days waiting for a midterm, and finding
/// out the next time they happen to open Unify is not finding out.
///
/// Everything about it is written to fail quietly. No session, no network,
/// a portal that has stopped publishing marks, a reply in a shape this
/// cannot read — each one leaves the phone exactly as it was.
Future<void> _checkForNewMarks() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SharedPreferencesAsync store = SharedPreferencesAsync();
  final NotificationPrefs prefs = await NotificationPrefsStore(store).load();
  if (!prefs.newMarks) {
    return;
  }

  final PortalCredentials credentials = KeystorePortalCredentials();
  final PortalSession? session = await credentials.read();
  if (session == null) {
    return;
  }

  final GradeBook? book = await fetchGradeBook(
    PortalApi(PortalClient()),
    credentials,
    session,
  );
  if (book == null || !book.available || book.current == null) {
    return;
  }

  final MarksToldStore told = MarksToldStore(store);

  // The first fetch records what is already there and says nothing.
  // Installing the app in week nine would otherwise deliver one
  // notification per mark on the portal, which is how somebody learns to
  // switch notifications off.
  if (await told.isFirstRun) {
    await told.save(allMarkKeys(book));
    return;
  }

  final List<NewMark> fresh = newMarksIn(book, await told.load());
  if (fresh.isEmpty) {
    return;
  }

  final L l10n = await L.delegate.load(const Locale('en'));
  final NotificationService notifications = NotificationService();
  await notifications.initialise(l10n);

  if (fresh.length == 1) {
    final NewMark mark = fresh.single;
    await notifications.showMessage(
      title: l10n.gradesMarkArrived(mark.node.name, mark.course.title),
      // Both numbers, because they are different and this is exactly where
      // students confuse them: 83 out of 100 is 24.9 points of the course.
      body: l10n.gradesMarkArrivedBody(
        formatMark(mark.node.score ?? 0),
        formatMark(mark.node.maxScore),
        formatMark(mark.node.earned),
      ),
      l10n: l10n,
      channel: UnifyChannel.marks,
    );
  } else {
    // Five marks released at once is one piece of news, not five.
    await notifications.showMessage(
      title: l10n.gradesMarksArrived('${fresh.length}'),
      body: fresh
          .map((NewMark m) => m.course.code ?? m.course.title)
          .toSet()
          .join(' · '),
      l10n: l10n,
      channel: UnifyChannel.marks,
    );
  }

  await told.save(allMarkKeys(book));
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
        // Connected, not unmetered: the mark check is two small JSON
        // replies every six hours, and a student on mobile data is exactly
        // the one who wants to know a mark has landed. The re-planning half
        // of this task needs no network and runs either way — Android only
        // delays the task, it does not split it.
        networkType: NetworkType.connected,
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
