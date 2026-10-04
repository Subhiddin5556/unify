import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'admin_announcements_screen.dart';
import 'admin_bell_schedule_sheet.dart';
import 'admin_code_sheet.dart';
import 'admin_history_screen.dart';
import 'admin_holidays_sheet.dart';
import 'admin_semester_sheet.dart';

/// Everything an admin sets up once and rarely touches again.
class AdminMoreScreen extends ConsumerWidget {
  const AdminMoreScreen({super.key, this.onExit});

  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminTabMore,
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
                UListSection(
                  children: <Widget>[
                    UListRow(
                      label: l10n.adminAnnouncements,
                      onTap: () => Navigator.of(context).push<void>(
                        PageRouteBuilder<void>(
                          pageBuilder: (_, _, _) =>
                              const AdminAnnouncementsScreen(),
                        ),
                      ),
                    ),
                    UListRow(
                      label: l10n.adminSemester,
                      onTap: () => showSemesterSheet(context),
                    ),
                    UListRow(
                      label: l10n.adminHolidays,
                      onTap: () => showHolidaysSheet(context),
                    ),
                    UListRow(
                      label: l10n.adminBellSchedule,
                      onTap: () => showBellScheduleSheet(context),
                    ),
                    UListRow(
                      label: l10n.adminHistory,
                      onTap: () => Navigator.of(context).push<void>(
                        PageRouteBuilder<void>(
                          pageBuilder: (_, _, _) => const AdminHistoryScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: USpace.s32),
                UListSection(
                  children: <Widget>[
                    UListRow(
                      label: l10n.adminImportGetTemplate,
                      showChevron: false,
                      onTap: () => _shareTemplate(context),
                    ),
                    UListRow(
                      label: l10n.adminChangeAdminCode,
                      onTap: () => showAdminCodeSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: USpace.s32),
                UListSection(
                  children: <Widget>[
                    UListRow(
                      label: l10n.adminExit,
                      destructive: true,
                      showChevron: false,
                      onTap: () async {
                        await ref
                            .read(sessionProvider.notifier)
                            .exitAdminMode();
                        onExit?.call();
                      },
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

  /// Shares the real `.xlsx` template.
  ///
  /// It ships as an asset, and sharing needs a file on disk, so it is written
  /// into the temporary directory first. Readme §8: the second sheet explains
  /// every column, which is why the file is worth sharing rather than a list of
  /// column names.
  Future<void> _shareTemplate(BuildContext context) async {
    final L l10n = L.of(context);
    const String asset = 'templates/unify-timetable-template.xlsx';

    final ByteData data = await rootBundle.load(asset);
    final Directory directory = await getTemporaryDirectory();
    final File file = File('${directory.path}/unify-timetable-template.xlsx');
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path)],
        subject: l10n.adminImportGetTemplate,
      ),
    );
  }




}
