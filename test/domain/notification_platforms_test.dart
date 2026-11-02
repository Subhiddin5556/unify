import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/l10n/app_localizations.dart';
import 'package:unify/services/notifications/notification_channels.dart';
import 'package:unify/services/notifications/notification_service.dart';

/// Every notification, described for both platforms.
///
/// **The bug this exists to prevent cost iOS the whole feature.** Everything
/// in `NotificationService` resolved the Android implementation and nothing
/// else, so on an iPhone `initialize` threw `ArgumentError('iOS settings must
/// be set...')`, the catch left the service not ready, and from then on every
/// reminder was silently dropped and the test row reported "couldn't send it".
/// Nothing in the app said why, and nothing failed in CI, because the only
/// platform anybody ran tests on was the one that worked.
///
/// So: a channel that cannot describe itself to iOS fails here.
void main() {
  late L l10n;

  setUpAll(() async {
    l10n = await L.delegate.load(const Locale('en'));
  });

  test('every channel describes itself to both platforms', () {
    for (final UnifyChannel channel in UnifyChannel.values) {
      final NotificationDetails details = channel.notificationDetails(l10n);

      expect(
        details.android,
        isNotNull,
        reason: '${channel.id} has no Android details',
      );
      expect(
        details.iOS,
        isNotNull,
        reason:
            '${channel.id} has no iOS details, which is how an iPhone ends up '
            'with no notifications at all',
      );
    }
  });

  test('iOS groups a channel under its own thread', () {
    // Nine class reminders in a week stack into one row in Notification
    // Centre rather than nine, and the evening summary stays out of that
    // stack. The channel id is the obvious thing to group by, and it is also
    // the one Android already uses.
    final Set<String?> threads = <String?>{
      for (final UnifyChannel channel in UnifyChannel.values)
        channel.darwinDetails().threadIdentifier,
    };

    expect(threads.length, UnifyChannel.values.length);
    expect(threads, containsAll(UnifyChannel.values.map((c) => c.id)));
  });

  test('the summary does not light the screen, and a reminder does', () {
    // iOS's half of `importance`. A class starting in ten minutes earns an
    // interruption; the evening summary arrives while the phone is on a desk,
    // and waking somebody for it is the fastest way to have it switched off.
    expect(
      UnifyChannel.summary.interruptionLevel,
      InterruptionLevel.passive,
    );
    expect(UnifyChannel.reminders.interruptionLevel, InterruptionLevel.active);
    expect(UnifyChannel.changes.interruptionLevel, InterruptionLevel.active);

    expect(UnifyChannel.summary.darwinDetails().presentSound, isFalse);
    expect(UnifyChannel.reminders.darwinDetails().presentSound, isTrue);
  });

  test('nothing asks to draw a badge it never updates', () {
    // A red dot that never clears is what makes students switch an app's
    // notifications off entirely, and Unify keeps no count to put in one.
    for (final UnifyChannel channel in UnifyChannel.values) {
      expect(channel.darwinDetails().presentBadge, isFalse);
    }
  });

  test('a notification arriving while the app is open is still seen', () {
    // The iOS failure nobody reports, because it looks like it works in
    // testing: without these, a reminder that fires while Unify is on screen
    // is delivered to the app and shown to nobody.
    for (final UnifyChannel channel in UnifyChannel.values) {
      expect(channel.darwinDetails().presentBanner, isTrue);
      expect(channel.darwinDetails().presentList, isTrue);
    }
  });

  test('the iOS pending limit is the system one', () {
    // `UNUserNotificationCenter` keeps 64 and refuses the rest, and a full
    // week of a heavy timetable comes to around fifty-five — so this is
    // reached by a real student. `apply` takes the soonest 64, which is the
    // right end to keep.
    expect(NotificationService.iosPendingLimit, 64);
  });
}
