import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';
import 'pressable.dart';

/// One day in the Week screen's strip.
class UDayStripEntry {
  const UDayStripEntry({
    required this.date,
    this.hasChanges = false,
    this.isOff = false,
  });

  final DateTime date;

  /// Shows a small dot, so a student can see at a glance which days moved.
  final bool hasChanges;

  /// A holiday, or a day inside the break. Drawn dim, which is the same thing
  /// the app already says about a past or cancelled lesson — so scrolling ahead
  /// shows which days are not teaching days without inventing a new colour.
  final bool isOff;
}

/// The Mon–Sat strip at the top of Week.
///
/// Today's date number is amber. The selected day sits in a raised pill. Days
/// with changes get a dot. Sunday appears only when the caller includes it,
/// which it should do only when Sunday has lessons.
class UDayStrip extends StatelessWidget {
  /// How tall the strip is at the reader's text size.
  ///
  /// The caller has to know: a `PageView` must be given a height, and this is
  /// the only place that knows what is inside one of these.
  ///
  /// **Measured off the two line heights, not off a scaled constant.** The
  /// week screen used to ask `textScaler.scale(44)` — what a 44-point font
  /// becomes — for a box holding a 12-point label over a 17-point number.
  /// Android's scaling is a curve that grows small text much more than large,
  /// so at the system's bigger settings the box grew by a twentieth while its
  /// contents grew by a third, and the strip overflowed by six pixels.
  static double height(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle style) =>
        scaler.scale(style.fontSize!) * (style.height ?? 1);

    // 8 + 8 padding, two 4px gaps, the 4px change dot, and 2 of air.
    const double fixed = USpace.s8 * 2 + USpace.s4 * 2 + 4 + 2;
    return fixed + line(UText.caption1) + line(UText.headline);
  }

  const UDayStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.today,
    required this.onSelect,
  });

  final List<UDayStripEntry> days;

  /// Date-only.
  final DateTime selected;

  /// Date-only. Its number is drawn amber.
  final DateTime today;

  final ValueChanged<DateTime> onSelect;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final DateFormat weekdayFormat = DateFormat.E(locale);

    return Row(
      children: days
          .map(
            (UDayStripEntry entry) => Expanded(
              child: _Day(
                entry: entry,
                label: weekdayFormat.format(entry.date),
                isSelected: _sameDay(entry.date, selected),
                isToday: _sameDay(entry.date, today),
                onTap: () => onSelect(entry.date),
              ),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.entry,
    required this.label,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final UDayStripEntry entry;
  final String label;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return UPressable(
      onTap: onTap,
      haptic: UPressHaptic.selection,
      semanticLabel: DateFormat.yMMMMEEEEd(
        Localizations.localeOf(context).toLanguageTag(),
      ).format(entry.date),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: USpace.s4),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: isSelected ? UColor.surfaceRaised : null,
            shape: USquircle.border(URadius.chip + 4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: USpace.s8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  style: UText.caption1.copyWith(color: UColor.textSecondary),
                  maxLines: 1,
                ),
                const SizedBox(height: USpace.s4),
                Text(
                  '${entry.date.day}',
                  style: UText.headline
                      .copyWith(
                        color: isToday
                            ? UColor.now
                            : entry.isOff
                            ? UColor.textTertiary
                            : UColor.textPrimary,
                      )
                      .tabular,
                ),
                const SizedBox(height: USpace.s4),
                // Reserve the dot's space always, so numbers never shift.
                SizedBox(
                  height: 4,
                  width: 4,
                  child: entry.hasChanges
                      ? const DecoratedBox(
                          decoration: BoxDecoration(
                            color: UColor.next,
                            shape: BoxShape.circle,
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
