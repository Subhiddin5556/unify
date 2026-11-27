import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import 'profile_cards.dart';

/// The grade point average, as the registry computes it.
///
/// Both figures when the portal sends both, side by side; one if one.
///
/// The figure is amber — the colour this app uses for the thing that is
/// happening to you — because on a screen of grey rows the average is the one
/// number a student came here for. No icon beside the heading: "GPA" is three
/// letters and needs no pictogram, and the mortarboard it used to carry was
/// the only decoration on the screen.
class GpaCard extends StatelessWidget {
  const GpaCard({super.key, required this.gpa, required this.l10n});

  final Gpa gpa;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final bool both = gpa.current != null && gpa.cumulative != null;

    return UProfileCard(
      title: l10n.gpaTitle,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (gpa.current != null)
            Expanded(
              child: _Figure(value: gpa.current!, label: l10n.gpaCurrent),
            ),
          if (both) Container(width: 1, height: 52, color: UColor.hairline),
          if (gpa.cumulative != null)
            Expanded(
              child: _Figure(
                value: gpa.cumulative!,
                label: l10n.gpaCumulative,
              ),
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final double value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Text(
        formatMark(value),
        style: UText.largeTitle.copyWith(color: UColor.now).tabular,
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
