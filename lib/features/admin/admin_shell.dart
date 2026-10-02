import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/accent.dart';
import '../../design/components/tab_bar.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'admin_courses_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_more_screen.dart';
import 'admin_timetable_screen.dart';

/// The admin panel: Dashboard · Timetable · Courses · More.
///
/// Readme §6.3: the same app and the same components, but every primary action
/// turns blue. That is one [UAccentScope] at the top — nothing below it knows
/// which mode it is in, which is why a button cannot be the wrong colour here.
class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key, this.onExit, this.onPreviewAsStudent});

  final VoidCallback? onExit;
  final VoidCallback? onPreviewAsStudent;

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _index = 0;

  static const int _timetableTab = 1;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return UAccentScope(
      accent: UAccent.admin,
      child: ColoredBox(
        color: UColor.bg,
        child: Stack(
          children: <Widget>[
            MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: MediaQuery.paddingOf(context).copyWith(
                  bottom: MediaQuery.paddingOf(context).bottom + UTabBar.height,
                ),
              ),
              child: IndexedStack(
                index: _index,
                children: <Widget>[
                  AdminDashboardScreen(
                    onOpenTimetable: () =>
                        setState(() => _index = _timetableTab),
                    onPreviewAsStudent: widget.onPreviewAsStudent,
                  ),
                  const AdminTimetableScreen(),
                  const AdminCoursesScreen(),
                  AdminMoreScreen(onExit: widget.onExit),
                ],
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: UTabBar(
                index: _index,
                onSelect: (int next) => setState(() => _index = next),
                items: <UTabItem>[
                  UTabItem(
                    label: l10n.adminTabDashboard,
                    icon: UIcons.dashboard,
                    activeIcon: UIconsFill.dashboard,
                  ),
                  UTabItem(
                    label: l10n.adminTabTimetable,
                    icon: UIcons.week,
                    activeIcon: UIconsFill.week,
                  ),
                  UTabItem(
                    label: l10n.adminTabCourses,
                    icon: UIcons.courses,
                    activeIcon: UIconsFill.courses,
                  ),
                  UTabItem(
                    label: l10n.adminTabMore,
                    icon: UIcons.more,
                    activeIcon: UIconsFill.more,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
