import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../tokens.dart';

/// The ring on the Today hero: how much of the current class is behind you.
///
/// 64px across with a 6px stroke, on a 10% white track. It animates smoothly
/// between updates rather than jumping, and it rebuilds only itself — the
/// clock must never drive a whole screen.
class UProgressRing extends StatelessWidget {
  const UProgressRing({
    super.key,
    required this.progress,
    this.size = 64,
    this.stroke = 6,
    this.color = UColor.now,
    this.child,
  });

  /// 0 at the start of the class, 1 at the end.
  final double progress;

  final double size;
  final double stroke;
  final Color color;

  /// Usually the minutes left.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
      duration: motionDuration(context),
      curve: UMotion.easeOut,
      builder: (BuildContext context, double value, Widget? child) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(
            progress: value,
            stroke: stroke,
            color: color,
          ),
          child: child == null ? null : Center(child: child),
        ),
      ),
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.stroke,
    required this.color,
  });

  final double progress;
  final double stroke;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = (size.shortestSide - stroke) / 2;

    final Paint track = Paint()
      ..color = UColor.ringTrack
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, track);

    if (progress <= 0) {
      return;
    }

    final Paint arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Twelve o'clock.
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.stroke != stroke;
}
