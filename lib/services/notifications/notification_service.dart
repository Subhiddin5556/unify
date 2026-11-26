import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/dates.dart';
import '../../domain/reminder_planner.dart';
import '../../l10n/app_localizations.dart';
import 'notification_channels.dart';
import 'reminder_wording.dart';

/// Where a notification wants to take you when it is tapped.
@immutable
class NotificationTarget {
  const NotificationTarget({required this.date, this.lessonKey});

  /// Date-only.
  final DateTime date;

  /// The lesson to open, if the notification was about one.
  final String? lessonKey;

  /// Encoded into the notification's payload, which both platforms hand
  /// back on tap.
  String encode() => '${Dates.key(date)}|${lessonKey ?? ''}';

  static NotificationTarget? decode(String? payload) {
    if (payload == null || payload.isEmpty) {
      return null;
    }
    final List<String> parts = payload.split('|');
    final DateTime? date = DateTime.tryParse(parts.first);
    if (date == null) {
      return null;
    }
    return NotificationTarget(
      date: DateTime(date.year, date.month, date.day),
      lessonKey: parts.length > 1 && parts[1].isNotEmpty ? parts[1] : null,
    );
  }
}

/// Why a test notification did or did not appear.
enum TestNotification {
  /// It went out. If nothing shows now, the phone is silencing it.
  sent,

  /// The system is refusing to let Unify post. Final until the student
  /// changes it in system settings — on either platform.
  noPermission,

  /// The service could not start, or posting threw.
  notReady,
}

/// Everything local notifications, on both platforms.
///
/// on every sync the whole plan is cancelled and rebuilt from the
/// latest data, so a reminder can never outlive the lesson it was about. The
/// deciding is [planReminders]'s job; this only puts the result on the clock.
///
/// **Every call in here used to be Android-only, and the cost was the whole
/// feature on iOS.** `initialize` throws `ArgumentError('iOS settings must be
/// set...')` when it is handed Android settings alone, the catch below left
/// `_ready` false, and from then on [apply] returned without scheduling
/// anything and [sendTest] reported "not ready" — so an iPhone received no
/// reminder, ever, and nothing said why. The permission calls had the same
/// shape: they resolve the *Android* implementation, which on iOS is null, so
/// [hasPermission] answered a flat no to a phone that had said yes.
///
/// Hence the rule this file now follows: **nothing resolves a platform
/// implementation without the other platform's branch beside it.**
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  bool _ready = false;

  /// Set when the app was launched by tapping a notification, so the router can
  /// open the right day once it is up.
  NotificationTarget? launchTarget;

  /// Called when a notification is tapped while the app is running.
  void Function(NotificationTarget target)? onTapped;

  /// Prepares the plugin, the time zone database and the channels.
  ///
  /// Safe to call more than once, and safe to call on a device that has denied
  /// everything — nothing here throws, because failing to set up notifications
  /// must never stop the app from opening.
  Future<void> initialise(L l10n) async {
    if (_ready) {
      return;
    }
    try {
      tz_data.initializeTimeZones();
      // Scheduling is done in the device's own zone, so a reminder for 07:50
      // means 07:50 where the student is, including after they travel.
      final TimezoneInfo zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object {
      // A device with an unrecognised zone still gets reminders, just computed
      // against UTC.
    }

    try {
      await _plugin.initialize(
        // Both platforms, always. `initialize` throws outright on iOS when
        // `iOS` is null — not a quiet no-op — which is what silently disabled
        // notifications on every iPhone.
        //
        // All three permissions are asked for `false` here: iOS would
        // otherwise show the system prompt during the very first launch,
        // before a student has seen the app, which is the one moment they have
        // no reason to say yes. `askToNotify` asks for them later, on the same
        // beat Android does — just after a successful sign-in.
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: _handleResponse,
      );

      // Channels are Android's own idea; iOS has nothing to create.
      final AndroidFlutterLocalNotificationsPlugin? android = _android;
      for (final UnifyChannel channel in UnifyChannel.values) {
        await android?.createNotificationChannel(channel.channel(l10n));
      }

      final NotificationAppLaunchDetails? launch = await _plugin
          .getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        launchTarget = NotificationTarget.decode(
          launch?.notificationResponse?.payload,
        );
      }
      _ready = true;
    } on Object {
      // Leave _ready false; scheduling will simply do nothing.
    }
  }

  void _handleResponse(NotificationResponse response) {
    final NotificationTarget? target = NotificationTarget.decode(
      response.payload,
    );
    if (target != null) {
      onTapped?.call(target);
    }
  }

  // --- the two platform handles ---------------------------------------------
  //
  // Everything that used to reach for the Android one alone goes through these
  // instead, so a missing iOS branch is visible at the call site.

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  /// Asks the system to allow notifications: the Android 13+ runtime
  /// permission, or iOS's own alert-sound-badge prompt.
  ///
  /// On iOS this is the prompt, and it is only ever shown once per install
  /// however many times it is called — after that the answer comes back
  /// unchanged and the way in is Settings → Notifications → Unify.
  Future<bool> requestPermission() async {
    final bool? granted = switch (defaultTargetPlatform) {
      // No `badge`: nothing in Unify keeps a count, so asking for permission
      // to draw one would be asking for something it does not use. It
      // defaults to false, which is the answer wanted.
      TargetPlatform.iOS => await _ios?.requestPermissions(
        alert: true,
        sound: true,
      ),
      _ => await _android?.requestNotificationsPermission(),
    };
    return granted ?? false;
  }

  Future<bool> hasPermission() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // `isEnabled` is the one that answers the question being asked: whether
      // Unify may post at all. A phone that has allowed notifications but
      // turned off sounds is still a phone that gets reminders.
      final NotificationsEnabledOptions? options = await _ios
          ?.checkPermissions();
      return options?.isEnabled ?? false;
    }
    return await _android?.areNotificationsEnabled() ?? false;
  }

  /// Asks for the notification permission, at the one moment it makes sense
  /// to: a student has just signed in and is looking at the app.
  ///
  /// This replaced an explainer screen of Unify's own, which stood between
  /// signing in and the timetable and asked the same question twice — once in
  /// Unify's words and once in Android's. One screen fewer to get through, and
  /// the permission is asked for where the decision is already being made.
  ///
  /// Nothing is asked when the answer is already yes, so signing in again on a
  /// phone that has said yes shows no dialog. Android itself stops showing the
  /// prompt after two refusals, and iOS never shows it twice at all, which is
  /// why there is no second ask here: from then on the switches in Profile and
  /// its test row are the way back.
  ///
  /// Nothing to do with exact alarms. `USE_EXACT_ALARM` is declared in the
  /// manifest and granted on install, so asking for it separately would only
  /// have thrown a student into a system settings page on their way in.
  Future<bool> askToNotify(L l10n) async {
    await initialise(l10n);
    if (!_ready) {
      return false;
    }
    if (await hasPermission()) {
      return true;
    }
    return requestPermission();
  }

  /// Whether a reminder can be put on the clock to the minute.
  ///
  /// An Android question only — `SCHEDULE_EXACT_ALARM` is Android's, and iOS
  /// has no equivalent to refuse: a `UNCalendarNotificationTrigger` fires when
  /// it says it will. So iOS answers yes rather than inheriting the `false`
  /// that a null Android implementation used to give it, which would have put
  /// every iPhone on the inexact path for no reason.
  Future<bool> canScheduleExactly() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return true;
    }
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  /// How many pending notifications iOS will hold for one app.
  ///
  /// A hard system limit, not a guideline: `UNUserNotificationCenter` keeps 64
  /// and refuses the rest. A full week of a heavy timetable comes to around
  /// fifty-five — six days of eight lessons plus the evening summaries — so
  /// this is reached by a real student rather than only in theory.
  ///
  /// It matters which 64. [apply] is handed a plan already sorted by when each
  /// reminder fires, so submitting the lot would have iOS drop whichever ones
  /// it liked least — and the ones a student actually needs are the soonest.
  /// Taking the first 64 keeps tomorrow and loses next Friday, which is the
  /// right way round: the next sync re-plans the week anyway, so the far end
  /// of the window is replaced long before it arrives.
  static const int iosPendingLimit = 64;

  /// Cancels everything and schedules the given plan.
  ///
  /// One call, because a plan is only ever correct as a whole: adding to an old
  /// plan is how a student ends up being reminded about a class that moved.
  Future<void> apply(List<PlannedReminder> plan, L l10n) async {
    if (!_ready) {
      return;
    }
    await _plugin.cancelAll();

    final bool exact = await canScheduleExactly();
    final AndroidScheduleMode mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final List<PlannedReminder> scheduling =
        defaultTargetPlatform == TargetPlatform.iOS &&
            plan.length > iosPendingLimit
        ? plan.take(iosPendingLimit).toList(growable: false)
        : plan;

    for (final PlannedReminder reminder in scheduling) {
      final UnifyChannel channel = reminder.kind == ReminderKind.dailySummary
          ? UnifyChannel.summary
          : UnifyChannel.reminders;

      try {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: ReminderWording.title(reminder, l10n),
          body: ReminderWording.body(reminder, l10n),
          scheduledDate: tz.TZDateTime.from(reminder.at, tz.local),
          notificationDetails: channel.notificationDetails(l10n),
          androidScheduleMode: mode,
          payload: NotificationTarget(
            date: reminder.forDate,
            lessonKey: reminder.lesson?.key,
          ).encode(),
        );
      } on Object {
        // One reminder failing to schedule must not cost the rest of the week.
        continue;
      }
    }
  }

  /// Starts up, asks for permission if it has to, and shows one — reporting
  /// exactly which of those failed.
  ///
  /// This used to be three calls made in order by the settings screen, each
  /// able to fail silently, with the screen left to guess what had happened
  /// from nothing. Doing the whole sequence here means there is one place that
  /// knows, and one answer to show.
  Future<TestNotification> sendTest(L l10n) async {
    await initialise(l10n);
    if (!_ready) {
      return TestNotification.notReady;
    }

    // Asking only when it is actually needed: a student who taps this has
    // already decided they want one.
    if (!await hasPermission()) {
      await requestPermission();
      if (!await hasPermission()) {
        // Android stops showing the dialog after two refusals and iOS after
        // one, so this is final until they change it in system settings
        // themselves — which is what `settingsTestBlocked` tells them to do,
        // in that platform's own words.
        return TestNotification.noPermission;
      }
    }

    try {
      await _plugin.show(
        id: 0,
        title: l10n.notifyTestTitle,
        body: l10n.notifyTestBody,
        notificationDetails: UnifyChannel.reminders.notificationDetails(l10n),
      );
      return TestNotification.sent;
    } on Object {
      return TestNotification.notReady;
    }
  }

  /// Shows a change, an announcement, or a mark that has just landed.
  ///
  /// [channel] decides which switch in the phone's own settings turns it
  /// off. Marks are a separate one from timetable changes on purpose: a
  /// student who does not want to hear about a room moving may very much
  /// want to hear about a midterm.
  Future<void> showMessage({
    required String title,
    required String body,
    required L l10n,
    DateTime? date,
    UnifyChannel channel = UnifyChannel.changes,
  }) async {
    if (!_ready) {
      return;
    }
    await _plugin.show(
      id: title.hashCode & 0x7FFFFFFF,
      title: title,
      body: body,
      notificationDetails: channel.notificationDetails(l10n),
      payload: date == null ? null : NotificationTarget(date: date).encode(),
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
