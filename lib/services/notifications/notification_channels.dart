import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';

/// Unify's three Android notification channels.
///
/// `docs/development.md` names them, and the split matters: a student who finds the evening
/// summary too much can switch that one off in Android's own settings without
/// losing the alert that a class has moved.
enum UnifyChannel {
  summary('unify_daily_summary'),
  reminders('unify_class_reminders'),
  changes('unify_changes');

  const UnifyChannel(this.id);

  final String id;

  String name(L l10n) => switch (this) {
    UnifyChannel.summary => l10n.channelSummary,
    UnifyChannel.reminders => l10n.channelReminders,
    UnifyChannel.changes => l10n.channelChanges,
  };

  String description(L l10n) => switch (this) {
    UnifyChannel.summary => l10n.channelSummaryDescription,
    UnifyChannel.reminders => l10n.channelRemindersDescription,
    UnifyChannel.changes => l10n.channelChangesDescription,
  };

  /// A class starting in ten minutes earns a sound and a heads-up. The evening
  /// summary does not: it arrives while the phone is on a desk, and waking
  /// someone for it would be the fastest way to have it switched off.
  Importance get importance => switch (this) {
    UnifyChannel.summary => Importance.defaultImportance,
    UnifyChannel.reminders => Importance.high,
    UnifyChannel.changes => Importance.high,
  };

  Priority get priority => switch (this) {
    UnifyChannel.summary => Priority.defaultPriority,
    UnifyChannel.reminders => Priority.high,
    UnifyChannel.changes => Priority.high,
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
    // And the icon as it really looks, at the side of the notification, which
    // is the one place Android will draw it in colour. Without it a reminder
    // is a line of text with a tinted shape in the corner; with it, it is
    // recognisably from Unify at a glance in a crowded shade.
    largeIcon: const DrawableResourceAndroidBitmap('ic_notification_large'),
  );

  AndroidNotificationChannel channel(L l10n) => AndroidNotificationChannel(
    id,
    name(l10n),
    description: description(l10n),
    importance: importance,
  );
}
