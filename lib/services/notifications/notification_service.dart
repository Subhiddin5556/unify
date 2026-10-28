import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/reminder_planner.dart';
import '../../l10n/app_localizations.dart';
import 'notification_channels.dart';

/// Where a notification wants to take you when it is tapped.
@immutable
class NotificationTarget {
  const NotificationTarget({required this.date, this.lessonKey});

  /// Date-only.
  final DateTime date;

  /// The lesson to open, if the notification was about one.
  final String? lessonKey;

  /// Encoded into the notification's payload, which Android hands back on tap.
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

  /// Android is refusing to let Unify post. Final until the student changes it
  /// in system settings.
  noPermission,

  /// The service could not start, or posting threw.
  notReady,
}


/// Everything local notifications.
///
/// `docs/development.md`: on every sync the whole plan is cancelled and rebuilt from the
/// latest data, so a reminder can never outlive the lesson it was about. The
/// deciding is [planReminders]'s job; this only puts the result on the clock.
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
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
        onDidReceiveNotificationResponse: _handleResponse,
      );

      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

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

  /// Asks for the Android 13+ notification permission.
  Future<bool> requestPermission() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final bool granted =
        await android?.requestNotificationsPermission() ?? false;
    return granted;
  }

  Future<bool> hasPermission() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.areNotificationsEnabled() ?? false;
  }

  /// Asks Android for the notification permission, at the one moment it makes
  /// sense to: a student has just signed in and is looking at the app.
  ///
  /// This replaced an explainer screen of Unify's own, which stood between
  /// signing in and the timetable and asked the same question twice — once in
  /// Unify's words and once in Android's. One screen fewer to get through, and
  /// the permission is asked for where the decision is already being made.
  ///
  /// Nothing is asked when the answer is already yes, so signing in again on a
  /// phone that has said yes shows no dialog. Android itself stops showing the
  /// prompt after two refusals, which is why there is no second ask here: from
  /// then on the switches in Profile and its test row are the way back.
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

  Future<bool> canScheduleExactly() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.canScheduleExactNotifications() ?? false;
  }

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

    for (final PlannedReminder reminder in plan) {
      final UnifyChannel channel = reminder.kind == ReminderKind.dailySummary
          ? UnifyChannel.summary
          : UnifyChannel.reminders;

      try {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: _title(reminder, l10n),
          body: _body(reminder, l10n),
          scheduledDate: tz.TZDateTime.from(reminder.at, tz.local),
          notificationDetails: NotificationDetails(
            android: channel.details(l10n),
          ),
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
        // Android stops showing the dialog after two refusals, so this is
        // final until they change it in system settings themselves.
        return TestNotification.noPermission;
      }
    }

    try {
      await _plugin.show(
        id: 0,
        title: l10n.notifyTestTitle,
        body: l10n.notifyTestBody,
        notificationDetails: NotificationDetails(
          android: UnifyChannel.reminders.details(l10n),
        ),
      );
      return TestNotification.sent;
    } on Object {
      return TestNotification.notReady;
    }
  }

  /// Shows a change or an announcement that arrived by push.
  Future<void> showMessage({
    required String title,
    required String body,
    required L l10n,
    DateTime? date,
  }) async {
    if (!_ready) {
      return;
    }
    await _plugin.show(
      id: title.hashCode & 0x7FFFFFFF,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: UnifyChannel.changes.details(l10n),
      ),
      payload: date == null ? null : NotificationTarget(date: date).encode(),
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  // --- wording -------------------------------------------------------------

  String _title(PlannedReminder reminder, L l10n) => switch (reminder.kind) {
    ReminderKind.dailySummary => l10n.notifySummaryTitle(reminder.classCount),
    ReminderKind.beforeClass => l10n.notifyBeforeClassTitle(
      reminder.lesson?.subject ?? '',
      reminder.at.difference(reminder.lesson!.startsAt).inMinutes.abs(),
    ),
  };

  String _body(PlannedReminder reminder, L l10n) => switch (reminder.kind) {
    ReminderKind.dailySummary => l10n.notifySummaryBody(
      reminder.firstLesson?.start.format() ?? '',
      reminder.firstLesson?.subject ?? '',
      _room(reminder.firstLesson, l10n),
    ),
    ReminderKind.beforeClass => _roomOnly(reminder.lesson, l10n),
  };

  /// ", Room 204" — or nothing at all, rather than a dangling comma.
  String _room(ResolvedLesson? lesson, L l10n) {
    final String? room = lesson?.room;
    if (room == null || room.isEmpty) {
      return '';
    }
    return l10n.notifyRoomSuffix(_roomLabel(room, l10n));
  }

  String _roomOnly(ResolvedLesson? lesson, L l10n) {
    final String? room = lesson?.room;
    if (room == null || room.isEmpty) {
      return '';
    }
    return _roomLabel(room, l10n);
  }

  /// The same rule the lesson row uses: a bare number takes the word "Room", a
  /// room that already names itself does not.
  String _roomLabel(String room, L l10n) {
    final String trimmed = room.trim();
    final bool isBareNumber =
        !trimmed.contains(' ') && trimmed.contains(RegExp('[0-9]'));
    return isBareNumber ? l10n.roomNumber(trimmed) : trimmed;
  }
}
