import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'tokens.dart';
import 'typography.dart';

/// The Unify mark — "The ambient U."
///
/// A white U with flat-cut terminals, standing in the same amber-and-blue glow
/// that sits behind the Today header: amber (*now*) over one shoulder, blue
/// (*next*) under the other. The two colours still mean what they mean
/// everywhere else in the app, but they are the light the letter stands in
/// rather than the letter itself — which is what stopped the point where they
/// met reading as glare once the mark was 48px wide on a launcher.
///
/// The geometry is identical to `brand/app-icon.svg` and `tool/mark.py`, so the
/// drawn mark and the shipped icon can never drift apart.
class UnifyMark extends StatelessWidget {
  const UnifyMark({
    super.key,
    this.size = 96,
    this.progress = 1,
    this.glow = true,
  });

  final double size;

  /// How much of the stroke is drawn, from the top of the left arm (0) round to
  /// the top of the right arm (1).
  final double progress;

  /// Whether the light behind the letter is drawn with it.
  ///
  /// On for the sign-in screen, which is where the mark is seen large and the
  /// glow is the whole point. Off wherever the mark is small or sits on
  /// something that already has its own light.
  final bool glow;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: UnifyMarkPainter(progress: progress, glow: glow),
    ),
  );
}

class UnifyMarkPainter extends CustomPainter {
  const UnifyMarkPainter({this.progress = 1, this.glow = true});

  final double progress;
  final bool glow;

  // The master artwork is 1024×1024. Stroked and capped flat, the mark itself
  // occupies a 496×496 box with this top-left corner, so fitting *that* box to
  // the widget means `UnifyMark(size: 96)` really is 96px of mark.
  static const double _box = 496;
  static const Offset _origin = Offset(264, 270);
  static const double _strokeWidth = 112;

  /// The glow, in master coordinates: where each light sits, how far it
  /// reaches, and how bright it is at its centre.
  ///
  /// The icon's two lights, pulled in tight around the letter and taken down
  /// to about a third of their strength. On a launcher the glow has a tile to
  /// fill and an edge to stop at; here it has a black screen and neither, and
  /// at the icon's own size and opacity it reads as a smudge over the top half
  /// of the sign-in screen rather than as light behind a mark.
  static const List<({Color colour, Offset centre, double radius, double alpha})>
  _lights = <({Color colour, Offset centre, double radius, double alpha})>[
    (colour: UColor.now, centre: Offset(372, 378), radius: 360, alpha: 0.22),
    (colour: UColor.next, centre: Offset(652, 658), radius: 360, alpha: 0.20),
  ];

  /// The stroke, in master coordinates, drawn in the direction the welcome
  /// screen animates it: down the left arm, round the bottom, up the right.
  static Path buildPath() => Path()
    ..moveTo(332, 270)
    ..lineTo(332, 530)
    ..arcTo(
      // y grows downwards, so sweeping negative from π runs through the bottom.
      Rect.fromCircle(center: const Offset(512, 530), radius: 180),
      math.pi,
      -math.pi,
      false,
    )
    ..lineTo(692, 270);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) {
      return;
    }
    final double scale = size.shortestSide / _box;

    canvas.save();
    canvas.scale(scale);
    canvas.translate(-_origin.dx, -_origin.dy);

    if (glow) {
      _paintGlow(canvas);
    }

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
        // Flat terminals and a round join: a typographic U rather than the
        // horseshoe that round caps on a stroke this heavy produce.
        ..strokeCap = StrokeCap.butt
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFFFFFFF),
    );
    canvas.restore();
  }

  /// The two lights, brought up with the stroke rather than switched on.
  ///
  /// They lead the draw a little — the light is there before the letter is
  /// finished — and they are painted as circles rather than over the whole
  /// canvas so nothing is drawn where the gradient has already faded out.
  void _paintGlow(Canvas canvas) {
    final double opacity = (progress * 2.2).clamp(0.0, 1.0);
    for (final ({
      Color colour,
      Offset centre,
      double radius,
      double alpha,
    })
    light in _lights) {
      canvas.drawCircle(
        light.centre,
        light.radius,
        Paint()
          ..shader = ui.Gradient.radial(
            light.centre,
            light.radius,
            <Color>[
              light.colour.withValues(alpha: light.alpha * opacity),
              light.colour.withValues(alpha: light.alpha * opacity * 0.34),
              light.colour.withValues(alpha: 0),
            ],
            // A middle stop, because a straight fade to nothing leaves a
            // visible rim where it ends. The icon does not need one: there the
            // glow runs off the edge of its own tile before it can show a seam.
            const <double>[0, 0.45, 1],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(UnifyMarkPainter old) =>
      old.progress != progress || old.glow != glow;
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
