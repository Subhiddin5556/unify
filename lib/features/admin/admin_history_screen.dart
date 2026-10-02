import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/sheet.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Past publishes, newest first, each one restorable.
///
/// Readme §8: restoring re-publishes a snapshot through the same
/// check → preview → publish path as any other publish, so there is no second
/// code path that could write something the normal one would have refused.
class AdminHistoryScreen extends ConsumerWidget {
  const AdminHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final List<TimetableVersion> versions =
        ref.watch(adminVersionsProvider).value ?? const <TimetableVersion>[];
    final String locale = Localizations.localeOf(context).toLanguageTag();

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminHistory,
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
                if (versions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: USpace.s40),
                    child: Text(
                      l10n.adminNoHistory,
                      style: UText.body.copyWith(color: UColor.textSecondary),
                    ),
                  )
                else
                  UListSection(
                    children: <Widget>[
                      for (final TimetableVersion version in versions)
                        UListRow(
                          label: version.summary,
                          value: DateFormat(
                            'd MMM, HH:mm',
                            locale,
                          ).format(version.createdAt),
                          onTap: () => _confirmRestore(context, ref, version),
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

  Future<void> _confirmRestore(
    BuildContext context,
    WidgetRef ref,
    TimetableVersion version,
  ) {
    final L l10n = L.of(context);
    return showUSheet<void>(
      context,
      title: l10n.adminRestoreConfirm,
      builder: (BuildContext sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(
          USpace.screenX,
          0,
          USpace.screenX,
          USpace.s16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(version.summary, style: UText.body),
            const SizedBox(height: USpace.s8),
            Text(
              l10n.adminRestoreConfirmBody,
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
            ),
            const SizedBox(height: USpace.s24),
            UPrimaryButton(
              label: l10n.adminRestore,
              onPressed: () async {
                Navigator.of(sheet).pop();
                await ref
                    .read(adminRepositoryProvider)
                    .restoreVersion(version.id);
                invalidateAdminData(ref);
                if (context.mounted) {
                  showUToast(context, l10n.adminRestored, success: true);
                }
              },
            ),
            const SizedBox(height: USpace.s8),
            Center(
              child: UTextButton(
                label: l10n.actionCancel,
                onPressed: () => Navigator.of(sheet).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
