import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/app_update.dart';
import '../../l10n/app_localizations.dart';

/// The one screen in Unify a student cannot get past.
///
/// It exists for a single situation: the portal has changed something this
/// build reads wrongly, so what the app would show is not a stale timetable
/// but a **wrong** one. A stale timetable is worth showing — that is what the
/// whole offline-first side of the app is for. A wrong one is worse than
/// nothing, because a student acts on it.
///
/// Everything about it is therefore narrow on purpose:
///
/// * only the portal can put anybody here, by publishing a floor — see
///   [AppRelease.minimum]. No build decides this about itself, and no date in
///   the code expires anything.
/// * it is reached only on positive evidence, never on a failed check or an
///   unreadable version — see [standingOf].
/// * the reason is the portal's own sentence where they wrote one, because
///   "an update is required" tells a student nothing they can use.
///
/// There is no "later". That is the whole point of it, and it is why the bar
/// for sending anybody here is as high as it is.
class UpdateBlockedScreen extends ConsumerWidget {
  const UpdateBlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final AppUpdate update =
        ref.watch(appUpdateProvider).value ?? const AppUpdate();
    final AppStore store = ref.watch(appStoreProvider);
    final String? url = update.release.urlFor(store);
    final String? needed = update.release.minimum;

    return ColoredBox(
      color: UColor.bg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: USpace.screenX,
            vertical: USpace.s24,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.updateBlockedTitle, style: UText.title1),
              const SizedBox(height: USpace.s12),
              Text(
                // The portal's sentence where there is one: they know which
                // change broke this build and the app does not.
                update.release.message ?? l10n.updateBlockedBody,
                style: UText.body.copyWith(color: UColor.textSecondary),
              ),
              if (needed != null) ...<Widget>[
                const SizedBox(height: USpace.s16),
                Text(
                  l10n.updateVersions(UnifyConfig.versionLabel, needed),
                  style: UText.footnote
                      .copyWith(color: UColor.textTertiary)
                      .tabular,
                ),
              ],
              const SizedBox(height: USpace.s32),
              if (url != null)
                UPrimaryButton(
                  label: l10n.updateAction,
                  onPressed: () => _open(context, url, l10n),
                )
              else
                // No link published, so the only useful thing left is the
                // name of the store this phone actually has.
                Text(
                  store == AppStore.ios
                      ? l10n.updateHintIos
                      : l10n.updateHintAndroid,
                  style: UText.callout,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Out to the store, through the phone's own handler.
  ///
  /// The same shape as the announcement links on Updates: no `canLaunchUrl`
  /// first, and a toast rather than a dead button when nothing opens. The URL
  /// is the portal's, and `https` only — a store link is the one thing it is
  /// ever allowed to be.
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
