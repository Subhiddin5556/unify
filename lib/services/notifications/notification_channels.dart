import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';

/// Unify's three notification channels.
///
/// The split matters: a student who finds the evening summary too much can
/// switch that one off in Android's own settings without losing the alert that
/// a class has moved.
///
/// **Both platforms, from one enum.** Android has real channels; iOS has no
/// such thing, and the nearest equivalents are a thread identifier — which is
/// what groups a week of reminders into one stack in Notification Centre
/// instead of nine separate rows — and an interruption level, which is how iOS
/// is told that a class starting in ten minutes may light the screen and the
/// evening summary may not. Deriving both from the same three cases is what
/// stops the two platforms drifting apart the way they had: everything below
/// was Android-only, so an iPhone got no reminders at all.
enum UnifyChannel {
  summary('unify_daily_summary'),
  reminders('unify_class_reminders'),
  changes('unify_changes'),
  marks('unify_marks');

  const UnifyChannel(this.id);

  final String id;

  String name(L l10n) => switch (this) {
    UnifyChannel.summary => l10n.channelSummary,
    UnifyChannel.reminders => l10n.channelReminders,
    UnifyChannel.changes => l10n.channelChanges,
    UnifyChannel.marks => l10n.gradesChannelName,
  };

  String description(L l10n) => switch (this) {
    UnifyChannel.summary => l10n.channelSummaryDescription,
    UnifyChannel.reminders => l10n.channelRemindersDescription,
    UnifyChannel.changes => l10n.channelChangesDescription,
    UnifyChannel.marks => l10n.gradesChannelBody,
  };

  /// A class starting in ten minutes earns a sound and a heads-up. The evening
  /// summary does not: it arrives while the phone is on a desk, and waking
  /// someone for it would be the fastest way to have it switched off.
  Importance get importance => switch (this) {
    UnifyChannel.summary => Importance.defaultImportance,
    UnifyChannel.reminders => Importance.high,
    UnifyChannel.changes => Importance.high,
    // A mark is news, and it is the reason most students open the portal at
    // all. It earns the same weight as a class about to start.
    UnifyChannel.marks => Importance.high,
  };

  Priority get priority => switch (this) {
    UnifyChannel.summary => Priority.defaultPriority,
    UnifyChannel.reminders => Priority.high,
    UnifyChannel.changes => Priority.high,
    UnifyChannel.marks => Priority.high,
  };

  /// iOS's version of [importance]: whether the notification may light the
  /// screen up.
  ///
  /// `timeSensitive` is deliberately not used for the class reminder, tempting
  /// as it is. It needs the Time Sensitive Notifications entitlement, and an
  /// `active` alert already lights the screen and plays a sound — the only
  /// thing the entitlement buys is breaking through a Focus mode, which is not
  /// Unify's call to make for someone who has switched one on.
  InterruptionLevel get interruptionLevel => switch (this) {
    UnifyChannel.summary => InterruptionLevel.passive,
    UnifyChannel.reminders => InterruptionLevel.active,
    UnifyChannel.changes => InterruptionLevel.active,
    UnifyChannel.marks => InterruptionLevel.active,
  };

  AndroidNotificationDetails details(L l10n) => AndroidNotificationDetails(
    id,
    name(l10n),
    channelDescription: description(l10n),
    importance: importance,
    priority: priority,
    // A white silhouette of the mark: Android draws status bar icons as a mask,
    // so a coloured one would come out a white square.
    icon: 'ic_notification',
    color: UColor.now,
    // And no large icon. There used to be one — the icon as it really looks,
    // at the side of the notification — which meant every reminder arrived
    // carrying the mark twice: once as the small silhouette Android puts
    // beside the app name, and again as a tile on the right. Two of the same
    // logo on one notification is not branding, it is a mistake the reader
    // has to look past. The small one stays, because that is the one Android
    // guarantees a place for.
  );

  /// The same notification, as iOS wants it described.
  ///
  /// [id] doubles as the thread identifier, so iOS stacks a week of class
  /// reminders under one heading and keeps the evening summary out of that
  /// stack. The sound is the system default — Unify ships no sound file, and
  /// the summary is `passive`, which iOS delivers silently whatever this says.
  DarwinNotificationDetails darwinDetails() => DarwinNotificationDetails(
    threadIdentifier: id,
    interruptionLevel: interruptionLevel,
    // Explicit rather than inherited from the initialisation defaults: these
    // are the three that decide whether a notification arriving while Unify is
    // open on screen is seen at all. A reminder that only appears when the app
    // is closed is the iOS failure nobody reports, because it looks like it
    // works in testing.
    presentBanner: true,
    presentList: true,
    // The summary arrives while the phone is on a desk, and waking somebody
    // for it is the fastest way to have it switched off.
    presentSound: this != UnifyChannel.summary,
    // No badge. The count means nothing here — a reminder is read and gone,
    // and a red dot that never clears is what makes students switch an app's
    // notifications off entirely.
    presentBadge: false,
  );

  /// Everything one notification needs, on whichever platform it lands on.
  NotificationDetails notificationDetails(L l10n) =>
      NotificationDetails(android: details(l10n), iOS: darwinDetails());

  AndroidNotificationChannel channel(L l10n) => AndroidNotificationChannel(
    id,
    name(l10n),
    description: description(l10n),
    importance: importance,
  );
}
