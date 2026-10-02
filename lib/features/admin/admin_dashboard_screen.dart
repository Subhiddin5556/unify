import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/chips.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import 'admin_announcement_sheet.dart';
import 'admin_change_sheet.dart';
import 'admin_import_screen.dart';

/// What the admin sees first: whether the timetable is current, how many
/// courses and students there are, and the four things they actually do.
///
/// Readme §6.3 is explicit that there are no charts here. Three numbers and a
/// list of what happened.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({
    super.key,
    this.onOpenTimetable,
    this.onPreviewAsStudent,
  });

  final VoidCallback? onOpenTimetable;
  final VoidCallback? onPreviewAsStudent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final AdminStats stats =
        ref.watch(adminStatsProvider).value ?? const AdminStats();
    final List<TimetableVersion> versions =
        ref.watch(adminVersionsProvider).value ?? const <TimetableVersion>[];
    final String locale = Localizations.localeOf(context).toLanguageTag();

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminTabDashboard,
        eyebrow: UEyebrow(l10n.eyebrowAdmin, color: UColor.next),
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s8,
              USpace.screenX,
              USpace.s40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                _StatsCard(stats: stats, locale: locale),
                const SizedBox(height: USpace.s32),
                Text(l10n.adminQuickActions, style: UText.title3),
                const SizedBox(height: USpace.s12),
                UListSection(
                  children: <Widget>[
                    UListRow(
                      label: l10n.adminImportTimetable,
                      onTap: () =>
                          Navigator.of(context)
                              .push<void>(_route(const AdminImportScreen())),
                    ),
                    UListRow(
                      label: l10n.adminOneDayChange,
                      onTap: () => showOneDayChangeSheet(context, ref),
                    ),
                    UListRow(
                      label: l10n.adminNewAnnouncement,
                      onTap: () => showAnnouncementSheet(context, ref),
                    ),
                    UListRow(
                      label: l10n.adminPreviewAsStudent,
                      onTap: onPreviewAsStudent,
                    ),
                  ],
                ),
                const SizedBox(height: USpace.s32),
                Text(l10n.adminRecentActivity, style: UText.title3),
                const SizedBox(height: USpace.s12),
                if (versions.isEmpty)
                  UListSection(
                    children: <Widget>[
                      UListRow(label: l10n.adminNoHistory, showChevron: false),
                    ],
                  )
                else
                  UListSection(
                    children: <Widget>[
                      for (final TimetableVersion version in versions.take(5))
                        UListRow(
                          label: version.summary,
                          value: DateFormat(
                            'd MMM, HH:mm',
                            locale,
                          ).format(version.createdAt),
                          showChevron: false,
                        ),
                    ],
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  static PageRoute<void> _route(Widget child) =>
      PageRouteBuilder<void>(pageBuilder: (_, _, _) => child);
}

/// The three numbers, on one card.
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats, required this.locale});

  final AdminStats stats;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final DateTime? last = stats.lastPublishedAt;

    return USurface(
      padding: const EdgeInsets.all(USpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          UEyebrow(l10n.adminLastPublished),
          const SizedBox(height: USpace.s8),
          Text(
            last == null
                ? l10n.adminNeverPublished
                : DateFormat('EEEE d MMMM, HH:mm', locale).format(last),
            style: UText.title2.tabular,
          ),
          const SizedBox(height: USpace.s16),
          Row(
            children: <Widget>[
              UChip(
                label: l10n.adminCourseCount(stats.courseCount),
                tone: UChipTone.neutral,
                tabularFigures: true,
              ),
              const SizedBox(width: USpace.s8),
              Flexible(
                child: UChip(
                  label: l10n.adminActiveStudents(stats.activeStudents),
                  tone: UChipTone.neutral,
                  tabularFigures: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
