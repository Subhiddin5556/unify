import 'package:flutter/widgets.dart';

import '../haptics.dart';
import '../motion.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';

/// An iOS-style segmented control: a sunken track with a pill that slides to the
/// selected segment. A selection tick fires on every change.
class USegmentedControl<T> extends StatelessWidget {
  const USegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
  });

  /// In display order. Keep the labels short — two or three words at most.
  final List<({T value, String label})> segments;

  final T value;
  final ValueChanged<T> onChanged;

  static const double _height = 36;
  static const double _inset = 3;

  @override
  Widget build(BuildContext context) {
    final int index = segments.indexWhere(
      (({T value, String label}) s) => s.value == value,
    );

    return SizedBox(
      height: _height,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: UColor.surfaceRaised,
          shape: USquircle.border(URadius.chip),
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double segmentWidth =
                (constraints.maxWidth - _inset * 2) / segments.length;
            return Stack(
              children: <Widget>[
                if (index >= 0)
                  AnimatedPositioned(
                    duration: motionDuration(context, UMotion.quick),
                    curve: UMotion.easeOut,
                    left: _inset + segmentWidth * index,
                    top: _inset,
                    bottom: _inset,
                    width: segmentWidth,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: UColor.surfaceHighest,
                        shape: USquircle.border(URadius.chip - 2),
                      ),
                    ),
                  ),
                Row(
                  children: segments.map((({T value, String label}) segment) {
                    final bool isSelected = segment.value == value;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (isSelected) {
                            return;
                          }
                          UHaptics.selection();
                          onChanged(segment.value);
                        },
                        child: Center(
                          child: Text(
                            segment.label,
                            style: UText.subheadline.copyWith(
                              fontWeight:
                                  isSelected ? FontWeight.w600 : FontWeight.w400,
                              color: isSelected
                                  ? UColor.textPrimary
                                  : UColor.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
