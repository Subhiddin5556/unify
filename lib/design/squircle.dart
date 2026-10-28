import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Continuous ("squircle") corners, used on every corner in Unify.
///
/// Flutter 3.47 ships [RoundedSuperellipseBorder] and [ClipRSuperellipse]
/// natively, drawing true continuous curvature — the shape Apple uses. That
/// makes the `figma_squircle` fallback named in `docs/design-system.md` unnecessary, so we
/// carry one fewer dependency.
abstract final class USquircle {
  static ShapeBorder border(
    double radius, {
    BorderSide side = BorderSide.none,
  }) => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(radius),
    side: side,
  );

  /// For sheets, which are rounded along their top edge only.
  static ShapeBorder top(double radius) => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
  );

  /// A hairline outline — the only kind of border this app draws.
  static BorderSide get hairline =>
      const BorderSide(color: UColor.hairline);
}

/// A flat surface with continuous corners.
///
/// Depth in Unify comes from surface steps and 1px hairlines. There are no
/// drop shadows anywhere, so this never takes one.
class USurface extends StatelessWidget {
  const USurface({
    super.key,
    required this.child,
    this.color = UColor.surface,
    this.radius = URadius.card,
    this.padding,
    this.outlined = false,
    this.clip = false,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry? padding;

  /// Draws a hairline outline. Use only where a surface step alone is not
  /// enough to separate this from what sits behind it.
  final bool outlined;

  /// Clips [child] to the squircle. Costs a saveLayer, so it is off by default
  /// and should be turned on only when the child actually paints to the edge.
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final Widget content = padding == null
        ? child
        : Padding(padding: padding!, child: child);
    final BorderRadius corners = BorderRadius.circular(radius);

    Widget surface = DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        shape: USquircle.border(
          radius,
          side: outlined ? USquircle.hairline : BorderSide.none,
        ),
      ),
      child: content,
    );

    if (clip) {
      surface = ClipRSuperellipse(borderRadius: corners, child: surface);
    }
    return surface;
  }
}
