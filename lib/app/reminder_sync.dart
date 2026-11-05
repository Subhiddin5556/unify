import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/notification_preferences.dart';
import '../data/sync_policy.dart';
import '../domain/schedule_diff.dart';
import '../l10n/app_localizations.dart';
import '../services/notifications/notification_service.dart';
import '../services/notifications/reminder_scheduler.dart';
import '../services/widget/widget_bridge.dart';
import '../services/widget/widget_data.dart';
import 'providers.dart';

/// Keeps the scheduled reminders, the home screen widget and "what changed" in
/// step with the timetable, invisibly.
///
/// `docs/development.md`: re-plan on every sync — app open, app resume, or the background
/// task. This covers the first two by watching the data the screens already
/// watch, so there is no separate notion of "synced" that could drift from
/// what the student is looking at.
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

  /// One pass at a time. On a cold start four things ask for a plan almost at
  /// once — the first frame, the preferences loading, the cache, then the
  /// portal — and two passes that overlap both clear the same reminders before
  /// either has re-planned them, and both read the same "already told them"
  /// set before either has written it back. The second is the worse one: it is
  /// how a student gets told twice that the same class moved.
  bool _planning = false;
  bool _planAgain = false;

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
    if (state != AppLifecycleState.resumed) {
      return;
    }
    // Coming back to the app may mean the day has moved on, so the reminders
    // and the widget are always re-planned — that is local work and costs
    // nothing.
    //
    // Whether it also means asking the portal again is a different question.
    // It used to be answered "always", which is how a student switching
    // between a chat and the timetable through one lecture sent the portal the
    // same semester a dozen times.
    //
    // `resumeFreshFor`, not `freshFor`: a resume is held to the longer of the
    // two windows, because coming back to the app is not a student asking for
    // anything. In practice this almost never goes out, which is the point —
    // a pull-to-refresh is on every screen for the student who wants it now.
    final DateTime? synced = ref.read(repositoryProvider).lastSyncedAt;
    final bool stale =
        synced == null ||
        ref.read(nowProvider)().difference(synced).abs() >=
            SyncPolicy.resumeFreshFor;
    if (stale) {
      ref.invalidate(studentContextProvider);
    } else {
      _reschedule();
    }
  }

  Future<void> _ensureInitialised() async {
    if (_initialised || !mounted) {
      return;
    }
    _initialised = true;
    // Captured before the await: the words are needed on the far side of it,
    // and this widget may be gone by then.
    final L l10n = L.of(context);
    await ref.read(notificationServiceProvider).initialise(l10n);
  }

  /// Coalesces overlapping passes, and never throws.
  ///
  /// Every caller is a listener or a frame callback, so there is nobody to
  /// catch what this throws and nothing useful to do with it: a reminder that
  /// could not be planned is worth less than an error in front of the student,
  /// and the next sync will try again. Same instinct as [UHaptics].
  Future<void> _reschedule() async {
    if (_planning) {
      _planAgain = true;
      return;
    }
    _planning = true;
    try {
      do {
        _planAgain = false;
        await _plan();
      } while (_planAgain && mounted);
    } on Object catch (_) {
      // Deliberately quiet. See above.
    } finally {
      _planning = false;
    }
  }

  Future<void> _plan() async {
    await _ensureInitialised();
    if (!mounted) {
      return;
    }
    final L l10n = L.of(context);
    // Captured here with the words, and for the same reason: both are read on
    // the far side of an await, by which time this widget may be gone.
    final String locale = Localizations.localeOf(context).toLanguageTag();

    final StudentContext? data = ref.read(studentContextProvider).value;
    final ReminderScheduler scheduler = ref.read(reminderSchedulerProvider);
    final DateTime now = ref.read(nowProvider)();

    if (data == null) {
      // Nobody signed in: nothing to be reminded about, and nothing the home
      // screen may go on showing either.
      //
      // The widgets hold a week of lessons and draw from it without the app,
      // so a sign-out that only cleared the reminders would leave the last
      // student's timetable on the home screen for seven days — readable
      // without unlocking anything, on a phone that has just been handed
      // over. That is the leak the username-keyed cache exists to prevent, on
      // the one surface that does not need the app open to be read. So an
      // empty week goes over, and both widgets fall back to saying there is
      // nothing coming up.
      await scheduler.clear();
      await const WidgetBridge().publish(
        WidgetSnapshot(
          lessons: const <WidgetLesson>[],
          words: widgetWordsFrom(l10n),
          generatedAt: now.millisecondsSinceEpoch,
        ),
      );
      return;
    }

    final NotificationPrefs prefs =
        ref.read(notificationPrefsProvider).value ?? NotificationPrefs.defaults;

    await scheduler.reschedule(
      data: data.data,
      prefs: prefs,
      now: now,
      l10n: l10n,
    );

    // `docs/architecture.md`: the home screen widgets are re-fed after every
    // sync, with the week ahead rather than with a rendering of this minute.
    // The minute is theirs to keep — see `WidgetBridge`.
    await const WidgetBridge().publish(
      widgetSnapshotFor(
        data: data.data,
        now: now,
        l10n: l10n,
        locale: locale,
      ),
    );

    await _tellAboutChanges(data.changes, l10n);
  }

  /// Says once, and only once, that the timetable moved under them.
  ///
  /// This is what the push notification used to do. There is no server to send
  /// one any more, and there does not need to be: the sync itself knows what
  /// changed, and a local notification is indistinguishable to the person
  /// holding the phone.
  Future<void> _tellAboutChanges(List<ScheduleChange> changes, L l10n) async {
    if (changes.isEmpty) {
      return;
    }
    final ChangesToldStore store = ref.read(changesToldStoreProvider);
    final Set<String> told = await store.load();

    final List<ScheduleChange> fresh = <ScheduleChange>[
      for (final ScheduleChange change in changes)
        if (!told.contains(_keyOf(change))) change,
    ];
    if (fresh.isEmpty) {
      return;
    }

    await ref
        .read(notificationServiceProvider)
        .showMessage(
          title: l10n.changesTitle,
          body: fresh.length == 1
              ? _describeChange(fresh.single, l10n)
              : l10n.changesMany(fresh.length),
          l10n: l10n,
          date: fresh.first.date,
        );

    await store.save(<String>{
      ...told,
      for (final ScheduleChange change in fresh) _keyOf(change),
    });
  }

  static String _keyOf(ScheduleChange change) =>
      '${change.kind.name}|${change.lesson.slotKey}';

  /// "Culturology · Moved" — short enough for a lock screen.
  String _describeChange(ScheduleChange change, L l10n) {
    final String what = switch (change.kind) {
      ScheduleChangeKind.added => l10n.changeAdded,
      ScheduleChangeKind.removed => l10n.changeRemoved,
      ScheduleChangeKind.moved => l10n.changeMoved,
    };
    return '${change.lesson.subject} · $what';
  }

  @override
  Widget build(BuildContext context) {
    // Both of these change the plan, and both are already watched by screens,
    // so there is no third source of truth to keep in step.
    ref.listen<AsyncValue<StudentContext?>>(studentContextProvider, (
      _,
      AsyncValue<StudentContext?> next,
    ) {
      if (next.hasValue) {
        _reschedule();
      }
    });
    ref.listen<AsyncValue<NotificationPrefs>>(notificationPrefsProvider, (
      _,
      AsyncValue<NotificationPrefs> next,
    ) {
      if (next.hasValue) {
        _reschedule();
      }
    });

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

/// Where the keys of already-announced changes are kept.
final Provider<ChangesToldStore> changesToldStoreProvider =
    Provider<ChangesToldStore>(
      (Ref ref) => ChangesToldStore(SharedPreferencesAsync()),
    );
