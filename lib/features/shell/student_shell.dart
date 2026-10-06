import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/reminder_sync.dart';
import '../../design/components/tab_bar.dart';
import '../../design/haptics.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../services/notifications/notification_service.dart';
import '../settings/settings_screen.dart';
import '../shared/lesson_sheet.dart';
import '../today/today_screen.dart';
import '../updates/updates_screen.dart';
import '../week/week_screen.dart';

/// The student app: Today · Week · Updates · Settings.
///
/// Content scrolls behind the translucent tab bar, which is why the bar is
/// blurred rather than solid.
class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({
    super.key,
    this.onLeftCourse,
    this.onOpenGallery,
    this.isPreview = false,
  });

  final VoidCallback? onLeftCourse;
  final VoidCallback? onOpenGallery;

  /// An admin looking at someone else's course through "Preview as student".
  ///
  /// The preview runs inside the admin's own session, so anything that writes
  /// to it has to be hidden: leaving the course would delete the admin's real
  /// membership, and changing the subgroup would change their real one. Both
  /// used to be offered here, and leaving did exactly that while appearing to
  /// do nothing, because a preview passes no onLeftCourse to route with.
  final bool isPreview;

  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  static const int _todayTab = 0;
  static const int _weekTab = 1;
  static const int _updatesTab = 2;

  int _index = _todayTab;

  /// One per tab, so tapping the tab you are already on goes back to the top.
  ///
  /// The screens build a CustomScrollView with no controller of its own, which
  /// attaches to the ambient PrimaryScrollController — so handing each tab its
  /// own is enough, and no screen has to know this is happening.
  final List<ScrollController> _scrollers = List<ScrollController>.generate(
    4,
    (_) => ScrollController(),
  );

  /// Lets Today's Tomorrow card and the Updates feed open a specific day.
  final GlobalKey<WeekScreenState> _weekKey = GlobalKey<WeekScreenState>();

  @override
  void dispose() {
    for (final ScrollController controller in _scrollers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Tapping the current tab again returns it to the top, as the tab bars in
  /// most apps do. Animated rather than jumped: landing at the top without
  /// having seen the distance travelled is disorienting.
  void _scrollToTop(int tab) {
    final ScrollController controller = _scrollers[tab];
    if (!controller.hasClients || controller.offset <= 0) {
      return;
    }
    UHaptics.selection();
    controller.animateTo(
      0,
      duration: UMotion.standard,
      curve: UMotion.easeOut,
    );
  }

  void _openDay(DateTime date) {
    setState(() => _index = _weekTab);
    // After the tab is built, so the week controller exists.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _weekKey.currentState?.showDate(date);
    });
  }

  void _openLesson(ResolvedLesson lesson) => showLessonSheet(context, lesson);

  /// Opening the feed is what makes its items read.
  ///
  /// The dots are cleared on the *next* build rather than immediately, so a
  /// student can actually see which items were new before they disappear.
  void _markUpdatesSeen() {
    final DateTime now = ref.read(nowProvider)();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(updatesSeenProvider.notifier).markSeen(now);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Readme §9: tapping a notification opens the right day or lesson — from a
    // cold start too, which is why the service holds on to the launch payload
    // until something is ready to act on it.
    wireNotificationTaps(ref, open: (NotificationTarget target) {
      if (mounted) {
        _openDay(target.date);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return ColoredBox(
      color: UColor.bg,
      child: Stack(
        children: <Widget>[
          // The tab bar is translucent and content scrolls behind it, so the
          // screens are told about it as extra bottom padding. Each one adds
          // MediaQuery.paddingOf(context).bottom to its own scroll padding, so
          // nothing ends up hidden under the bar.
          MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: MediaQuery.paddingOf(context).copyWith(
                bottom: MediaQuery.paddingOf(context).bottom + UTabBar.height,
              ),
            ),
            child: IndexedStack(
              index: _index,
              children: <Widget>[
                for (final (int tab, Widget screen) in <(int, Widget)>[
                  (0, TodayScreen(onOpenDay: _openDay, onTapLesson: _openLesson)),
                  (1, WeekScreen(key: _weekKey, onTapLesson: _openLesson)),
                  (2, UpdatesScreen(onOpenDay: _openDay)),
                  (
                    3,
                    SettingsScreen(
                      onLeftCourse: widget.onLeftCourse,
                      onOpenGallery: widget.onOpenGallery,
                      isPreview: widget.isPreview,
                    ),
                  ),
                ])
                  PrimaryScrollController(
                    controller: _scrollers[tab],
                    child: screen,
                  ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: UTabBar(
              index: _index,
              onSelect: (int next) {
                if (next == _index) {
                  _scrollToTop(next);
                  return;
                }
                setState(() => _index = next);
                if (next == _updatesTab) {
                  _markUpdatesSeen();
                }
              },
              items: <UTabItem>[
                UTabItem(
                  label: l10n.tabToday,
                  icon: UIcons.today,
                  activeIcon: UIconsFill.today,
                ),
                UTabItem(
                  label: l10n.tabWeek,
                  icon: UIcons.week,
                  activeIcon: UIconsFill.week,
                ),
                UTabItem(
                  label: l10n.tabUpdates,
                  icon: UIcons.updates,
                  activeIcon: UIconsFill.updates,
                ),
                UTabItem(
                  label: l10n.tabSettings,
                  icon: UIcons.settings,
                  activeIcon: UIconsFill.settings,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
