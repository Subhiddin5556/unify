import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'tokens.dart';
import 'typography.dart';

/// The Unify mark — "the day arc".
///
/// The sun's path over a horizon, with an amber dot sitting where you are in
/// the day, on flat black. Amber means *now* here exactly as it does on every
/// other screen, and it is the only coloured thing on the mark: the arc and
/// the horizon are white, so the dot is what the eye lands on.
///
/// The geometry is identical to `brand/app-icon.svg` and `tool/mark.py`, so
/// the drawn mark and the shipped icon can never drift apart. Three shapes,
/// not one path — that is the thing to know before changing any of this.
class UnifyMark extends StatelessWidget {
  const UnifyMark({super.key, this.size = 96, this.progress = 1});

  final double size;

  /// How much of the arc has been drawn, from its left-hand end (0) to its
  /// right (1). The dot rides the drawing head until it reaches where it
  /// belongs, and then waits there while the rest of the day is drawn in.
  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: UnifyMarkPainter(progress: progress)),
  );
}

class UnifyMarkPainter extends CustomPainter {
  const UnifyMarkPainter({this.progress = 1});

  final double progress;

  // The master artwork is 1024×1024. The mark occupies a 576×576 box with
  // this top-left corner, so fitting *that* box to the widget means
  // `UnifyMark(size: 96)` really is 96px of mark.
  //
  // Every number below is the same number in `tool/mark.py`, which draws the
  // launcher icons from it. Change one there, change it here.
  static const double _box = 576;
  static const Offset _origin = Offset(224, 224);

  /// The arc: a half circle, bowing up from its two ends.
  static const Offset arcCentre = Offset(512, 576);
  static const double arcRadius = 229;
  static const double arcStroke = 30;

  /// Held back, like the horizon, so the amber dot is the only thing at full
  /// strength and the eye lands on *now*.
  static const double arcOpacity = 0.38;

  /// The horizon under it.
  static const double baseY = 668;
  static const double baseX0 = 240;
  static const double baseX1 = 784;
  static const double baseStroke = 32;
  static const double baseOpacity = 0.22;

  /// How far along the arc the dot sits, and so where in the day it is. Not a
  /// half: a sun at the top of its arc is a clock at noon and nothing else,
  /// while two thirds along reads as a day in progress.
  static const double dotFraction = 0.68;
  static const double dotRadius = 75;

  /// A point on the arc, measured from its left-hand end.
  static Offset pointOnArc(double fraction) {
    final double angle = math.pi + fraction.clamp(0.0, 1.0) * math.pi;
    return Offset(
      arcCentre.dx + arcRadius * math.cos(angle),
      arcCentre.dy + arcRadius * math.sin(angle),
    );
  }

  /// The arc, in master coordinates, drawn left to right.
  static Path buildPath() => Path()
    ..addArc(
      Rect.fromCircle(center: arcCentre, radius: arcRadius),
      math.pi,
      math.pi,
    );

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) {
      return;
    }
    final double scale = size.shortestSide / _box;
    final double drawn = progress.clamp(0.0, 1.0);

    canvas.save();
    canvas.scale(scale);
    canvas.translate(-_origin.dx, -_origin.dy);

    // The horizon arrives first and quickly: it is the ground the rest of the
    // mark stands on, and an arc drawn over nothing has nowhere to be.
    final double ground = (drawn / 0.25).clamp(0.0, 1.0);
    canvas.drawLine(
      const Offset(baseX0, baseY),
      const Offset(baseX1, baseY),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseStroke
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFFFFF)
            .withValues(alpha: baseOpacity * ground),
    );

    Path arc = buildPath();
    if (drawn < 1) {
      final ui.PathMetric metric = arc.computeMetrics().first;
      arc = metric.extractPath(0, metric.length * drawn);
    }
    canvas.drawPath(
      arc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = arcStroke
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFFFFF).withValues(alpha: arcOpacity),
    );

    // The dot rides the head of the arc as it is drawn and stops where it
    // belongs, so the last thing the animation says is "and the rest of the
    // day is still ahead of you" rather than "here is a logo".
    canvas.drawCircle(
      pointOnArc(math.min(drawn, dotFraction)),
      dotRadius,
      Paint()..color = UColor.now,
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
