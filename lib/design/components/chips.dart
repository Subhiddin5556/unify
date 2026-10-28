import 'package:flutter/widgets.dart';

import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';

/// How loudly a chip speaks.
enum UChipTone {
  /// Brand colour at 14% behind the full brand colour. The default.
  tinted,

  /// A raised surface with secondary text. For facts, not signals.
  neutral,

  /// Cancellations and destructive states only.
  danger,
}

/// A small tinted label: "Week 6 · Even", "Lecture", "204 → 311", "Cancelled".
///
/// Chips carry one short fact. They never wrap and never grow a border.
class UChip extends StatelessWidget {
  const UChip({
    super.key,
    required this.label,
    this.tone = UChipTone.tinted,
    this.color,
    this.icon,
    this.tabularFigures = false,
  });

  final String label;
  final UChipTone tone;

  /// The brand colour for [UChipTone.tinted]. Defaults to amber.
  final Color? color;

  final Widget? icon;

  /// Turn on for chips holding times, dates or room numbers.
  final bool tabularFigures;

  @override
  Widget build(BuildContext context) {
    final Color brand = color ?? UColor.now;
    final (Color background, Color foreground) = switch (tone) {
      UChipTone.tinted => (UColor.tint(brand), brand),
      UChipTone.neutral => (UColor.surfaceRaised, UColor.textSecondary),
      UChipTone.danger => (UColor.tint(UColor.danger), UColor.danger),
    };

    TextStyle style = UText.footnote.copyWith(
      color: foreground,
      fontWeight: FontWeight.w500,
    );
    if (tabularFigures) {
      style = style.tabular;
    }

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: background,
        shape: USquircle.border(URadius.chip),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: USpace.s8,
          vertical: USpace.s4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              IconTheme.merge(
                data: IconThemeData(color: foreground, size: 13),
                child: icon!,
              ),
              const SizedBox(width: USpace.s4),
            ],
            Text(label, style: style, maxLines: 1),
          ],
        ),
      ),
    );
  }
}

/// NOW, NEXT, TOMORROW, WHAT CHANGED — and the date on Today.
///
/// Eyebrows are the **only uppercase text in the app**, which is exactly why
/// they read as a label rather than as shouting. This widget does the
/// uppercasing so no caller has to remember.
class UEyebrow extends StatelessWidget {
  const UEyebrow(
    this.label, {
    super.key,
    this.color,
    this.tabularFigures = false,
  });

  final String label;

  /// Defaults to secondary text. Pass amber for NOW and blue for NEXT.
  final Color? color;

  /// Turn on for the date eyebrow on Today.
  final bool tabularFigures;

  @override
  Widget build(BuildContext context) {
    TextStyle style = UText.eyebrow.copyWith(
      color: color ?? UColor.textSecondary,
    );
    if (tabularFigures) {
      style = style.tabular;
    }
    return Text(
      label.toUpperCase(),
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
