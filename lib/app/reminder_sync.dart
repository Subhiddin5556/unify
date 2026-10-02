import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notification_preferences.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../services/notifications/notification_service.dart';
import '../services/notifications/reminder_scheduler.dart';
import '../services/push/push_service.dart';
import '../services/widget/widget_bridge.dart';
import '../services/widget/widget_data.dart';
import 'providers.dart';

/// Keeps the scheduled reminders in step with the timetable, invisibly.
///
/// Readme §9: re-plan on every sync — app open, app resume, a push arriving, or
/// the background task. This covers the first three by watching the data the
/// screens already watch, so there is no separate notion of "synced" that could
/// drift from what the student is looking at.
///
/// It renders its child and nothing else.
class ReminderSync extends ConsumerStatefulWidget {
  const ReminderSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends ConsumerState<ReminderSync>
    with WidgetsBindingObserver {
  bool _initialised = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Riverpod 3's listen has no fireImmediately, so the first pass is explicit.
    // Deferred by a frame so Localizations is in place before the words are read.
    if (!_initialised) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reschedule());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app is a sync: a push may have arrived while it was
    // away, or the day may simply have moved on.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(studentContextProvider);
    }
  }

  Future<void> _ensureInitialised() async {
    if (_initialised || !mounted) {
      return;
    }
    _initialised = true;
    // Captured before any await: the words are needed on the far side of
    // several of them, and this widget may be gone by then.
    final L l10n = L.of(context);
    await ref.read(notificationServiceProvider).initialise(l10n);

    // Push is optional. Without Firebase this does nothing at all, which is a
    // supported state — readme §9.
    final PushService push = ref.read(pushServiceProvider);
    await push.initialise();
    push.onMessage = _onPush;
    await _syncTopics();
  }

  /// A push is a sync: refresh the timetable, re-plan the reminders, and show
  /// the message itself so it is not lost while the app is open.
  Future<void> _onPush(PushMessage message) async {
    if (!mounted) {
      return;
    }
    final L l10n = L.of(context);
    await ref
        .read(notificationServiceProvider)
        .showMessage(
          title: message.title,
          body: message.body,
          l10n: l10n,
          date: message.date,
        );
    ref
      ..invalidate(studentContextProvider)
      ..invalidate(updatesProvider);
  }

  /// Listens to the joined course's topic, and to everyone's.
  Future<void> _syncTopics() async {
    final String? courseId = ref.read(studentContextProvider).value?.course.id;
    if (courseId != null) {
      await ref.read(pushServiceProvider).subscribe(courseId);
    }
  }

  Future<void> _reschedule() async {
    await _ensureInitialised();
    if (!mounted) {
      return;
    }
    final L l10n = L.of(context);

    final StudentContext? data = ref.read(studentContextProvider).value;
    final ReminderScheduler scheduler = ref.read(reminderSchedulerProvider);

    if (data == null) {
      // No course, nothing to be reminded about.
      await scheduler.clear();
      return;
    }
    await ref.read(pushServiceProvider).subscribe(data.course.id);

    final NotificationPrefs prefs =
        ref.read(notificationPrefsProvider).value ??
        NotificationPrefs.defaults;

    final DateTime now = ref.read(nowProvider)();

    await scheduler.reschedule(
      course: data.course,
      subgroup: data.subgroup,
      data: data.data,
      prefs: prefs,
      now: now,
      l10n: l10n,
    );

    // Readme §6.4: the widget refreshes after every sync. It is fed the already
    // worded result rather than the raw timetable, so it cannot disagree with
    // the screens about which class is next.
    await const WidgetBridge().publish(
      buildWidgetData(
        course: data.course,
        subgroup: data.subgroup,
        data: data.data,
        now: now,
        describe: (ResolvedLesson lesson) => _describe(lesson, l10n),
        emptyMessage: l10n.widgetNothingComing,
      ),
      l10n,
    );
  }

  /// "Room 204 · 10:30" — the same shape the lesson rows use.
  String _describe(ResolvedLesson lesson, L l10n) {
    final String? room = lesson.room;
    final String time = lesson.start.format();
    if (room == null || room.isEmpty) {
      return time;
    }
    final bool isBareNumber =
        !room.contains(' ') && room.contains(RegExp('[0-9]'));
    return '${isBareNumber ? l10n.roomNumber(room) : room} · $time';
  }

  @override
  Widget build(BuildContext context) {
    // Both of these change the plan, and both are already watched by screens,
    // so there is no third source of truth to keep in step.
    ref.listen<AsyncValue<StudentContext?>>(
      studentContextProvider,
      (_, AsyncValue<StudentContext?> next) {
        if (next.hasValue) {
          _reschedule();
        }
      },
    );
    ref.listen<AsyncValue<NotificationPrefs>>(
      notificationPrefsProvider,
      (_, AsyncValue<NotificationPrefs> next) {
        if (next.hasValue) {
          _reschedule();
        }
      },
    );

    return widget.child;
  }
}

/// Opens the day a tapped notification was about.
///
/// Set up once, by the app shell, so a reminder tapped from the lock screen
/// lands on the right day rather than on whatever was last open.
void wireNotificationTaps(
  WidgetRef ref, {
  required void Function(NotificationTarget target) open,
}) {
  final NotificationService service = ref.read(notificationServiceProvider);
  service.onTapped = open;

  final NotificationTarget? launch = service.launchTarget;
  if (launch != null) {
    service.launchTarget = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => open(launch));
  }
}
