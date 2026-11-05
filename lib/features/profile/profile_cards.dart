import 'package:flutter/widgets.dart';

import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';

/// One card on Profile: an icon, a title, and whatever the card is about.
///
/// The reference design for this screen is the portal's own web profile —
/// white cards with soft shadows on a grey page. Unify is always dark and has
/// no shadows anywhere (`docs/design-system.md`), so a card here is the same thing said in
/// this app's language: a `surface` step above the black page, a continuous
/// 22px corner, and a hairline where one is needed. The layout, the order and
/// the content are the reference's; the materials are Unify's.
class UProfileCard extends StatelessWidget {
  const UProfileCard({super.key, required this.child, this.icon, this.title});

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

/// A line inside a card, tinted in the colour of whatever it is reporting.
///
/// Tinted rather than filled — the colour at 14% behind its own text, which
/// is the chip treatment `docs/design-system.md` describes — so it reads as
/// part of the card rather than an alert pasted onto it.
///
/// It was `UCardWarning`, and only ever amber or red. The attendance card now
/// states where a student stands whether or not there is anything wrong, and
/// a widget called Warning saying "good attendance" is a widget that will be
/// used wrongly by the next person who reads only its name.
class UCardNote extends StatelessWidget {
  const UCardNote({
    super.key,
    required this.text,
    required this.tone,
    this.icon = UIcons.warning,
  });

  final String text;

  /// Green, amber or red — the zone this is reporting. See [AbsenceStanding].
  final Color tone;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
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
            Icon(icon, size: 18, color: tone),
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
