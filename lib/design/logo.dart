import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'tokens.dart';
import 'typography.dart';

/// The Unify mark — "Two lights, one U."
///
/// One thick stroke with round ends. The left arm is amber (*now*), the right
/// arm is blue (*next*), and where they meet at the bottom the two blend into
/// white light: two parts becoming one.
///
/// The geometry is identical to `brand/app-icon.svg`, so the drawn mark and the
/// shipped icon can never drift apart.
class UnifyMark extends StatelessWidget {
  const UnifyMark({super.key, this.size = 96, this.progress = 1});

  final double size;

  /// How much of the stroke is drawn, from the top of the left arm (0) round to
  /// the top of the right arm (1).
  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: UnifyMarkPainter(progress: progress),
    ),
  );
}

class UnifyMarkPainter extends CustomPainter {
  const UnifyMarkPainter({this.progress = 1});

  final double progress;

  // The master artwork is 1024×1024. Stroked and capped, the mark itself
  // occupies a 520×520 box with this top-left corner, so fitting *that* box to
  // the widget means `UnifyMark(size: 96)` really is 96px of mark.
  static const double _box = 520;
  static const Offset _origin = Offset(252, 245);
  static const double _strokeWidth = 150;

  /// The stroke, in master coordinates, drawn in the direction the welcome
  /// screen animates it: down the left arm, round the bottom, up the right.
  static Path buildPath() => Path()
    ..moveTo(327, 320)
    ..lineTo(327, 505)
    ..arcTo(
      // y grows downwards, so sweeping negative from π runs through the bottom.
      Rect.fromCircle(center: const Offset(512, 505), radius: 185),
      math.pi,
      -math.pi,
      false,
    )
    ..lineTo(697, 320);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) {
      return;
    }
    final double scale = size.shortestSide / _box;

    canvas.save();
    canvas.scale(scale);
    canvas.translate(-_origin.dx, -_origin.dy);

    Path path = buildPath();
    if (progress < 1) {
      final ui.PathMetric metric = path.computeMetrics().first;
      path = metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0));
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        // Amber on the left, blue on the right, blending to white exactly where
        // the two arms meet at the bottom of the U.
        ..shader = ui.Gradient.linear(
          const Offset(252, 0),
          const Offset(772, 0),
          const <Color>[
            UColor.now,
            UColor.now,
            Color(0xFFFFFFFF),
            UColor.next,
            UColor.next,
          ],
          const <double>[0, 0.3, 0.5, 0.7, 1],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(UnifyMarkPainter old) => old.progress != progress;
}

/// Lowercase "unify" in Inter Display Bold, tracked −3%.
class UnifyWordmark extends StatelessWidget {
  const UnifyWordmark({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) => Text(
    'unify',
    style: TextStyle(
      inherit: false,
      fontFamily: UFont.display,
      fontSize: size,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: size * -0.03,
      color: UColor.textPrimary,
    ),
  );
}

/// The welcome screen's opening: the mark draws itself, then the wordmark
/// fades up underneath it.
class UnifyLockup extends StatefulWidget {
  const UnifyLockup({super.key, this.markSize = 96, this.onFinished});

  final double markSize;
  final VoidCallback? onFinished;

  @override
  State<UnifyLockup> createState() => _UnifyLockupState();
}

class _UnifyLockupState extends State<UnifyLockup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // The draw, then the wordmark.
    duration: UMotion.logoDraw + UMotion.standard,
  );

  late final Animation<double> _draw = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.72, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _word = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.72, 1, curve: UMotion.easeOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) {
      return;
    }
    if (reduceMotion(context)) {
      _controller.value = 1;
      widget.onFinished?.call();
    } else {
      _controller.forward().then((_) {
        if (mounted) {
          widget.onFinished?.call();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          UnifyMark(size: widget.markSize, progress: _draw.value),
          SizedBox(height: widget.markSize * 0.22),
          Opacity(
            opacity: _word.value,
            child: Transform.translate(
              offset: Offset(0, 8 * (1 - _word.value)),
              child: UnifyWordmark(size: widget.markSize * 0.35),
            ),
          ),
        ],
      ),
    );
  }
}
