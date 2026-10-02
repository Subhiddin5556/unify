import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Honours the system "remove animations" accessibility setting.
///
/// When it is on, Unify falls back to simple fades: no springs, no staggered
/// entries, no travelling. Read this before starting any non-trivial animation.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// [UMotion.standard], or something near-instant when motion is reduced.
Duration motionDuration(BuildContext context, [Duration? duration]) =>
    reduceMotion(context) ? Duration.zero : (duration ?? UMotion.standard);

/// A subtle staggered entry: an 8px rise under a fade, 30ms apart.
///
/// Used on first load only — never on every rebuild, which is what makes lists
/// feel restless.
class UEnter extends StatefulWidget {
  const UEnter({
    super.key,
    required this.child,
    this.index = 0,
    this.rise = 8,
  });

  final Widget child;
  final int index;
  final double rise;

  @override
  State<UEnter> createState() => _UEnterState();
}

class _UEnterState extends State<UEnter> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: UMotion.standard,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (reduceMotion(context)) {
      _controller.value = 1;
      return;
    }
    Future<void>.delayed(UMotion.stagger * widget.index, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> curved = CurvedAnimation(
      parent: _controller,
      curve: UMotion.easeOut,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (BuildContext context, Widget? child) => Opacity(
        opacity: curved.value,
        child: Transform.translate(
          offset: Offset(0, widget.rise * (1 - curved.value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
