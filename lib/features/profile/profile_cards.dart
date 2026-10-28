import 'package:flutter/widgets.dart';

import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';

/// One card on Profile: an icon, a title, and whatever the card is about.
///
/// The reference design for this screen is the portal's own web profile —
/// white cards with soft shadows on a grey page. Unify is always dark and has
/// no shadows anywhere (`docs/design-system.md`), so a card here is the same thing said in
/// this app's language: a `surface` step above the black page, a continuous
/// 22px corner, and a hairline where one is needed. The layout, the order and
/// the content are the reference's; the materials are Unify's.
class UProfileCard extends StatelessWidget {
  const UProfileCard({
    super.key,
    required this.child,
    this.icon,
    this.title,
  });

  final Widget child;
  final IconData? icon;
  final String? title;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: UColor.surface,
      shape: USquircle.border(URadius.card),
    ),
    child: Padding(
      padding: const EdgeInsets.all(USpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (title != null) ...<Widget>[
            Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 20, color: UColor.textSecondary),
                  const SizedBox(width: USpace.s8),
                ],
                Text(title!, style: UText.headline),
              ],
            ),
            const SizedBox(height: USpace.s16),
          ],
          child,
        ],
      ),
    ),
  );
}

/// How much of the allowance is gone.
///
/// Green, amber, red — the zones of [AbsenceStanding], handed in by the card so
/// the bar and the figure above it always say the same thing.
class UAbsenceBar extends StatelessWidget {
  const UAbsenceBar({
    super.key,
    required this.used,
    required this.limit,
    required this.tone,
  });

  /// May exceed [limit] — the bar fills and stops, the number does not.
  final double used;
  final int limit;

  /// Green, amber or red, decided by the card so the figure above and the bar
  /// below can never disagree.
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final double share = limit <= 0 ? 0 : (used / limit).clamp(0.0, 1.0);

    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          children: <Widget>[
            if (share > 0)
              Expanded(
                flex: (share * 1000).round(),
                child: ColoredBox(color: tone),
              ),
            if (share < 1)
              Expanded(
                flex: ((1 - share) * 1000).round(),
                child: const ColoredBox(color: UColor.surfaceHighest),
              ),
          ],
        ),
      ),
    );
  }
}

/// The banner inside the attendance card.
///
/// Tinted rather than filled — the brand colour at 14% behind its own text,
/// which is the chip treatment `docs/design-system.md` describes — so it reads as part of
/// the card rather than an alert pasted onto it.
class UCardWarning extends StatelessWidget {
  const UCardWarning({
    super.key,
    required this.text,
    required this.critical,
  });

  final String text;
  final bool critical;

  @override
  Widget build(BuildContext context) {
    final Color tone = critical ? UColor.danger : UColor.now;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tone.withValues(alpha: 0.14),
        shape: USquircle.border(URadius.chip),
      ),
      child: Padding(
        padding: const EdgeInsets.all(USpace.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(UIcons.warning, size: 18, color: tone),
            const SizedBox(width: USpace.s8),
            Expanded(
              child: Text(
                text,
                style: UText.footnote.copyWith(color: UColor.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A section that has nowhere to get its data from yet.
///
/// Said in as many words rather than left blank: an empty card is
/// indistinguishable from a student with no marks, and those are not the same
/// thing. See `docs/portal-api.md`.
class UNotAvailableYet extends StatelessWidget {
  const UNotAvailableYet({super.key, required this.body, required this.l10n});

  final String body;
  final L l10n;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(l10n.marksUnavailable, style: UText.body),
      const SizedBox(height: USpace.s4),
      Text(
        body,
        style: UText.footnote.copyWith(color: UColor.textTertiary),
      ),
    ],
  );
}
