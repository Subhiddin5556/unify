import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../tokens.dart';

/// A checkmark that draws itself, stroke-first, the way a hand would.
///
/// Used when a course code is accepted. Nothing else in the app confirms with a
/// tick, which is what makes it feel like an occasion.
class UCheckmark extends StatelessWidget {
  const UCheckmark({
    super.key,
    this.size = 28,
    this.color = UColor.onBrand,
    this.strokeWidth = 3,
    this.animate = true,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate || reduceMotion(context)) {
      return _paint(1);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: UMotion.standard,
      curve: UMotion.easeOut,
      builder: (BuildContext context, double value, _) => _paint(value),
    );
  }

  Widget _paint(double progress) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _CheckPainter(
        progress: progress,
        color: color,
        strokeWidth: strokeWidth,
      ),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) {
      return;
    }
    final double w = size.width;
    final double h = size.height;

    // Proportions of a checkmark that reads well at any size.
    final Path path = Path()
      ..moveTo(w * 0.22, h * 0.52)
      ..lineTo(w * 0.42, h * 0.72)
      ..lineTo(w * 0.78, h * 0.30);

    final ui.PathMetric metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.color != color;
}
