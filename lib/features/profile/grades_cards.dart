import 'package:flutter/widgets.dart';

import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import 'profile_cards.dart';

/// The grade point average, as the registry computes it.
///
/// Both figures when the portal sends both, side by side; one if one. The
/// scale is always beside the number, because "3.72" out of 4 and out of 5 are
/// different pieces of news.
class GpaCard extends StatelessWidget {
  const GpaCard({super.key, required this.gpa, required this.l10n});

  final Gpa gpa;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final bool both = gpa.current != null && gpa.cumulative != null;

    return UProfileCard(
      icon: UIcons.gpa,
      title: l10n.gpaTitle,
      child: Row(
        children: <Widget>[
          if (gpa.current != null)
            Expanded(
              child: _Figure(
                value: gpa.current!,
                scale: gpa.scale,
                label: l10n.gpaCurrent,
                l10n: l10n,
              ),
            ),
          if (both) Container(width: 1, height: 56, color: UColor.hairline),
          if (gpa.cumulative != null)
            Expanded(
              child: _Figure(
                value: gpa.cumulative!,
                scale: gpa.scale,
                label: l10n.gpaCumulative,
                l10n: l10n,
              ),
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.value,
    required this.label,
    required this.l10n,
    this.scale,
  });

  final double value;
  final double? scale;
  final String label;
  final L l10n;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Text(formatMark(value), style: UText.largeTitle.tabular),
      if (scale != null)
        Text(
          l10n.gpaOutOf(formatMark(scale!)),
          style: UText.footnote.copyWith(color: UColor.textTertiary),
        ),
      const SizedBox(height: USpace.s4),
      Text(
        label,
        style: UText.subheadline.copyWith(color: UColor.textSecondary),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

/// 38 rather than 38.0, and 3.72 rather than 3.7200000000000002 — marks are
/// written the way a registry writes them.
String formatMark(double value) => value == value.roundToDouble()
    ? value.round().toString()
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
