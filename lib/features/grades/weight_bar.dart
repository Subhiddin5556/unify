import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../domain/models.dart';

/// A course's hundred points, split the way its components are.
///
/// One segment per top-level component, sized by its weight — 30, 30, 40 for
/// an ordinary course — and each segment filled by what was earned in it.
///
/// This exists because the single number the portal sends is misleading on
/// its own. A student who scored 83% on the first midterm sees "25" against
/// the course and reads it as failure. The bar says the true thing in one
/// glance: a third of the course has been played, most of that third was
/// won, and two thirds are still to come.
///
/// Three states, and the middle one is the point:
///
/// * **earned** — amber, the app's colour for *now*: points banked.
/// * **lost** — red at low strength: marked, and not coming back.
/// * **open** — the track: not marked yet, still winnable.
class WeightBar extends StatelessWidget {
  const WeightBar({
    super.key,
    required this.components,
    this.height = 6,
    this.gap = 3,
  });

  final List<GradeNode> components;
  final double height;
  final double gap;

  @override
  Widget build(BuildContext context) {
    // A course with no components has no bar to draw. An empty Row of
    // flexible children would collapse to nothing anyway; returning early
    // says so on purpose.
    if (components.isEmpty) {
      return SizedBox(height: height);
    }

    return SizedBox(
      height: height,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < components.length; i++) ...<Widget>[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              // Weights are the portal's own and already sum to 100, so the
              // flex factors are the weights themselves. Rounded because
              // `Expanded` counts in whole numbers: a 16.67% child inside a
              // parent is the finest split seen, and ×100 keeps it.
              flex: (components[i].percent * 100).round().clamp(1, 1 << 30),
              child: _Segment(node: components[i], height: height),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.node, required this.height});

  final GradeNode node;
  final double height;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(height);

    if (!node.isGraded) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: UColor.ringTrack,
          borderRadius: radius,
        ),
      );
    }

    final int earned = (node.earned * 100).round();
    final int lost = (node.lost * 100).round();

    return ClipRRect(
      borderRadius: radius,
      child: Row(
        children: <Widget>[
          if (earned > 0)
            Expanded(
              flex: earned,
              child: const ColoredBox(color: UColor.now),
            ),
          if (lost > 0)
            Expanded(
              flex: lost,
              // The one place in the app where red is not an error: these are
              // marks that were available and are gone, which is a fact worth
              // seeing and not a warning to act on. Held well back so it
              // reads as absence rather than alarm.
              child: ColoredBox(color: UColor.danger.withValues(alpha: 0.45)),
            ),
          // A component marked at exactly zero has nothing to fill, and the
          // whole segment is loss. Both branches above skip a zero flex,
          // because Expanded rejects one.
          if (earned == 0 && lost == 0)
            const Expanded(child: ColoredBox(color: UColor.ringTrack)),
        ],
      ),
    );
  }
}
