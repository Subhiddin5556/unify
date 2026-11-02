import 'package:flutter/widgets.dart';

import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';
import 'profile_cards.dart';

/// Opens the privacy policy.
Future<void> openPrivacy(
  BuildContext context,
) => Navigator.of(context).push<void>(
  PageRouteBuilder<void>(
    pageBuilder: (BuildContext context, _, _) => const PrivacyScreen(),
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child,
        ) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: UMotion.easeOut)),
          child: FadeTransition(opacity: animation, child: child),
        ),
    transitionDuration: UMotion.standard,
    reverseTransitionDuration: UMotion.standard,
  ),
);

/// What Unify keeps, where it goes, and when it is deleted.
///
/// **Google Play requires this, and requires it here.** Its User Data policy
/// asks for a privacy policy "in the designated field within Play Console,
/// *and* a privacy policy link or text within the app itself" — of every app,
/// including one that collects nothing. The Console half is a page the
/// developer hosts; this is the other half, and it was missing, which is the
/// single most common reason a first upload is rejected.
///
/// It is **text rather than a link** on purpose. A link is only as good as the
/// page behind it, and a policy that 404s during review is worse than no
/// policy at all. Text also means it is readable on the plane, says exactly
/// what this build does rather than what some page said when it was written,
/// and is reviewed in the same pull request as the behaviour it describes.
///
/// Every claim below is checkable in this repository, which is the only reason
/// it is safe to make them: the one host the app can reach is `portal.dii.tj`
/// (`PortalClient`), there is no analytics, advertising or crash-reporting
/// dependency in `pubspec.yaml`, the token and password go to the platform
/// keystore (`PortalCredentials`), `allowBackup` is false, and signing out
/// clears all of it. **If any of that changes, this screen changes with it.**
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.privacyTitle,
        leading: UPressable(
          onTap: () => Navigator.of(context).pop(),
          haptic: UPressHaptic.selection,
          semanticLabel: l10n.back,
          child: const Padding(
            padding: EdgeInsets.all(USpace.s12),
            child: Icon(UIcons.back, size: 24, color: UColor.textPrimary),
          ),
        ),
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
                  l10n.privacyLead,
                  style: UText.body.copyWith(color: UColor.textSecondary),
                ),
                const SizedBox(height: USpace.s24),
                _Section(
                  icon: UIcons.profile,
                  title: l10n.privacyKeepsTitle,
                  body: l10n.privacyKeepsBody,
                ),
                const SizedBox(height: USpace.s16),
                _Section(
                  icon: UIcons.sync,
                  title: l10n.privacySendsTitle,
                  body: l10n.privacySendsBody,
                ),
                const SizedBox(height: USpace.s16),
                _Section(
                  icon: UIcons.signOut,
                  title: l10n.privacyDeleteTitle,
                  body: l10n.privacyDeleteBody,
                ),
                const SizedBox(height: USpace.s24),
                Text(
                  l10n.privacyContact,
                  style: UText.footnote.copyWith(color: UColor.textTertiary),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => UProfileCard(
    icon: icon,
    title: title,
    child: Text(
      body,
      style: UText.subheadline.copyWith(
        color: UColor.textSecondary,
        height: 1.45,
      ),
    ),
  );
}
