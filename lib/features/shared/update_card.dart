import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/toast.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';

/// "Update available · Unify 1.4.0 is out."
///
/// The soft half of the update gate, and the half that should do nearly all of
/// the work: a release that is merely newer gets one quiet card and a Later
/// that means it. Waved away, it does not come back until there is a release
/// newer than the one that was waved away — so a student who is not interested
/// is asked once per version rather than once per launch.
///
/// Both stores already nag about optional updates and both update by
/// themselves by default, so this is a nudge and not a mechanism. The
/// mechanism is `UpdateBlockedScreen`, and it is reserved for builds that are
/// actually wrong.
class UpdateCard extends ConsumerWidget {
  const UpdateCard({super.key, required this.update});

  final AppUpdate update;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final String? version = update.release.latest;
    if (version == null) {
      return const SizedBox.shrink();
    }
    final String? url = update.release.urlFor(ref.watch(appStoreProvider));

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: UColor.surface,
        shape: USquircle.border(URadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.updateAvailableTitle.toUpperCase(),
              style: UText.caption1.copyWith(
                color: UColor.next,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: USpace.s8),
            Text(l10n.updateAvailableBody(version), style: UText.headline),
            const SizedBox(height: USpace.s12),
            Row(
              children: <Widget>[
                UTextButton(
                  label: l10n.updateLater,
                  onPressed: () => ref
                      .read(appReleaseStoreProvider)
                      .dismiss(version)
                      .then((_) => ref.invalidate(appUpdateProvider)),
                ),
                const SizedBox(width: USpace.s8),
                // Nothing to tap when the portal published no link, and a
                // button that cannot do anything is worse than no button.
                if (url != null)
                  UTextButton(
                    label: l10n.updateAction,
                    onPressed: () => _open(context, url, l10n),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, String url, L l10n) async {
    final Uri? uri = Uri.tryParse(url);
    final bool opened =
        uri != null &&
        uri.isScheme('https') &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showUToast(context, l10n.updatesLinkFailed, isError: true);
    }
  }
}
