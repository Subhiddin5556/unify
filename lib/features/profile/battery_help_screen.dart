import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';

/// Why reminders might not arrive, and what to do about it.
///
/// Readme §9 asks for this by name, with steps for Xiaomi, Samsung, Huawei,
/// Oppo/Realme and Vivo. Those manufacturers kill background apps aggressively,
/// and a student whose reminders stop will otherwise conclude the app is broken
/// — which, from where they are standing, it is.
class BatteryHelpScreen extends ConsumerWidget {
  const BatteryHelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);

    final List<(String heading, String steps)> manufacturers =
        <(String, String)>[
          (l10n.batteryHelpGeneric, l10n.batteryHelpGenericSteps),
          (l10n.batteryHelpXiaomi, l10n.batteryHelpXiaomiSteps),
          (l10n.batteryHelpSamsung, l10n.batteryHelpSamsungSteps),
          (l10n.batteryHelpHuawei, l10n.batteryHelpHuaweiSteps),
          (l10n.batteryHelpOppo, l10n.batteryHelpOppoSteps),
          (l10n.batteryHelpVivo, l10n.batteryHelpVivoSteps),
        ];

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.batteryHelpTitle,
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
                Text(
                  l10n.batteryHelpIntro,
                  style: UText.body.copyWith(color: UColor.textSecondary),
                ),
                const SizedBox(height: USpace.s24),
                for (final (String heading, String steps) in manufacturers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: USpace.s12),
                    child: USurface(
                      padding: const EdgeInsets.all(USpace.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(heading, style: UText.headline),
                          const SizedBox(height: USpace.s4),
                          Text(
                            steps,
                            style: UText.subheadline.copyWith(
                              color: UColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: USpace.s20),
                Text(
                  l10n.batteryHelpExactAlarmsNote,
                  style: UText.footnote.copyWith(color: UColor.textTertiary),
                ),
                const SizedBox(height: USpace.s12),
                USecondaryButton(
                  label: l10n.batteryHelpExactAlarms,
                  onPressed: () => ref
                      .read(notificationServiceProvider)
                      .requestExactAlarms(),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
