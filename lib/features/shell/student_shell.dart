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
import '../grades/grades_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/lesson_sheet.dart';
import '../today/today_screen.dart';
import '../updates/updates_screen.dart';
import '../week/week_screen.dart';

/// The student app: Today · Week · Updates · Profile.
///
/// Content scrolls behind the translucent tab bar, which is why the bar is
/// blurred rather than solid.
class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key, this.initialTab, this.onSignedOut});

  /// Today, and the tab both home screen widgets open.
  static const int todayTab = 0;
  static const int weekTab = 1;
  static const int gradesTab = 2;

  /// Which tab to start on, or null for [todayTab].
  ///
  /// Only `/schedule/today` passes one, and it passes [todayTab] — which is
  /// where the shell starts anyway. It is passed all the same, so that the
  /// route a home screen widget opens says where it lands rather than relying
  /// on a default staying what it is.
  final int? initialTab;

  final VoidCallback? onSignedOut;

  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  late int _index = widget.initialTab ?? StudentShell.todayTab;

  /// One per tab, so tapping the tab you are already on goes back to the top.
  ///
  /// The screens build a CustomScrollView with no controller of its own, which
  /// attaches to the ambient PrimaryScrollController — so handing each tab its
  /// own is enough, and no screen has to know this is happening.
  final List<ScrollController> _scrollers = List<ScrollController>.generate(
    5,
    (_) => ScrollController(),
  );

  /// Lets Today's Tomorrow card and the what-changed sheet open a specific day.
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
    controller.animateTo(0, duration: UMotion.standard, curve: UMotion.easeOut);
  }

  void _openDay(DateTime date) {
    setState(() => _index = StudentShell.weekTab);
    // After the tab is built, so the week controller exists.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _weekKey.currentState?.showDate(date);
    });
  }

  void _openLesson(ResolvedLesson lesson) => showLessonSheet(context, lesson);

  @override
  void initState() {
    super.initState();
    // tapping a notification opens the right day or lesson — from a
    // cold start too, which is why the service holds on to the launch payload
    // until something is ready to act on it.
    wireNotificationTaps(
      ref,
      open: (NotificationTarget target) {
        if (mounted) {
          _openDay(target.date);
        }
      },
    );
  }

  /// Shows [tab], and clears anything a student had opened on top of it.
  ///
  /// Both halves matter for a home screen widget. Switching the tab behind an
  /// open lesson sheet, or behind the absences list pushed over Profile, lands
  /// them on exactly the screen they were already looking at — which is the
  /// thing a widget tap is meant to get them out of.
  void _showTab(int tab) {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((Route<dynamic> route) => route.isFirst);
    }
    if (tab != _index) {
      setState(() => _index = tab);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    // A home screen widget asking for a tab. Listened to rather than passed
    // in: see `tabRequestProvider` for why the route this arrives on cannot
    // carry it.
    ref.listen<TabRequest?>(tabRequestProvider, (
      TabRequest? _,
      TabRequest? next,
    ) {
      if (next != null && mounted) {
        _showTab(next.tab);
      }
    });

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
                  (
                    0,
                    TodayScreen(onOpenDay: _openDay, onTapLesson: _openLesson),
                  ),
                  (1, WeekScreen(key: _weekKey, onTapLesson: _openLesson)),
                  // Grades in the middle: it is the tab a student opens to
                  // find something out, where Today and Week are the two
                  // they open out of habit.
                  (2, GradesScreen(visible: _index == 2)),
                  (3, const UpdatesScreen()),
                  (4, ProfileScreen(onSignedOut: widget.onSignedOut)),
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
                  label: l10n.tabGrades,
                  icon: UIcons.grades,
                  activeIcon: UIconsFill.grades,
                ),
                UTabItem(
                  label: l10n.tabUpdates,
                  icon: UIcons.updates,
                  activeIcon: UIconsFill.updates,
                ),
                UTabItem(
                  label: l10n.tabProfile,
                  icon: UIcons.profile,
                  activeIcon: UIconsFill.profile,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
