import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../haptics.dart';
import '../motion.dart';
import '../tokens.dart';

/// What a press feels like.
enum UPressHaptic {
  none,

  /// Day changes, segmented controls.
  selection,

  /// Primary buttons.
  light,

  /// A code accepted, a timetable published.
  success,
}

/// Press feedback for everything tappable: scale to 0.97 with a slight dim,
/// released with a spring.
///
/// There are **no Material ripples anywhere in Unify** — this is what replaces
/// them. Wrap the thing being pressed, not a parent of it.
class UPressable extends StatefulWidget {
  const UPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.haptic = UPressHaptic.light,
    this.scale = UMotion.pressScale,
    this.dim = 0.88,
    this.semanticLabel,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final UPressHaptic haptic;

  /// How far the surface shrinks while held.
  final double scale;

  /// Opacity while held.
  final double dim;

  final String? semanticLabel;
  final HitTestBehavior behavior;

  bool get _enabled => onTap != null || onLongPress != null;

  @override
  State<UPressable> createState() => _UPressableState();
}

class _UPressableState extends State<UPressable>
    with SingleTickerProviderStateMixin {
  /// 0 = at rest, 1 = fully pressed.
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _down(TapDownDetails _) {
    if (reduceMotion(context)) {
      _press.value = 1;
      return;
    }
    _press.animateTo(1, duration: UMotion.quick, curve: UMotion.easeOut);
  }

  void _release() {
    if (reduceMotion(context)) {
      _press.value = 0;
      return;
    }
    // Critically damped, so a button never overshoots on the way back.
    _press.animateWith(
      SpringSimulation(UMotion.press, _press.value, 0, -_press.velocity),
    );
  }

  void _tap() {
    switch (widget.haptic) {
      case UPressHaptic.none:
        break;
      case UPressHaptic.selection:
        UHaptics.selection();
      case UPressHaptic.light:
        UHaptics.light();
      case UPressHaptic.success:
        UHaptics.success();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    Widget result = AnimatedBuilder(
      animation: _press,
      builder: (BuildContext context, Widget? child) {
        final double t = _press.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: 1 - (1 - widget.dim) * t,
          child: Transform.scale(
            scale: 1 - (1 - widget.scale) * t,
            child: child,
          ),
        );
      },
      child: widget.child,
    );

    if (widget._enabled) {
      result = GestureDetector(
        behavior: widget.behavior,
        onTapDown: _down,
        onTapUp: (TapUpDetails _) => _release(),
        onTapCancel: _release,
        onTap: _tap,
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                UHaptics.selection();
                widget.onLongPress!.call();
              },
        child: result,
      );
    }

    return Semantics(
      button: widget._enabled,
      enabled: widget._enabled,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      excludeSemantics: widget.semanticLabel != null,
      child: result,
    );
  }
}
