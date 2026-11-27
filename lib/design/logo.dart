import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'tokens.dart';
import 'typography.dart';

/// The Unify mark — "two bars, one sun".
///
/// DII's `ii` borrowed whole — two bars with square dots over them, the
/// letterforms the university's own mark is built from — with one change: the
/// first dot is Unify's round amber sun, and a horizon runs underneath.
/// Anyone at DII reads the university's letterforms first; everyone else
/// reads two columns of a timetable with today marked.
///
/// The amber is DII's `#FFC600`, not the app's `UColor.now`. The two are
/// close enough to look like a mistake rather than a choice when they are
/// seen together, so on the mark the university's value wins — and only on
/// the mark.
///
/// On the icon this stands on DII navy. Here it stands on whatever is behind
/// it, which in this app is black: a navy splash followed by a black app is
/// a seam, so the tile's colour belongs to the tile.
///
/// The geometry is identical to `brand/app-icon.svg` and `tool/mark.py`, down
/// to being stated in the same hundred-unit numbers the design was drawn in,
/// so the drawn mark and the shipped icon can never drift apart. Five shapes,
/// not one path — that is the thing to know before changing any of this.
class UnifyMark extends StatelessWidget {
  const UnifyMark({super.key, this.size = 96, this.progress = 1});

  final double size;

  /// How much of the mark has arrived, from nothing (0) to all of it (1).
  /// The horizon lands first, the two columns grow up out of it, and the sun
  /// rises last — see [UnifyMarkPainter.paint].
  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: UnifyMarkPainter(progress: progress)),
  );
}

/// One rounded bar of the mark, in the design's own hundred-unit
/// coordinates. Public only because the painter's shapes are.
@immutable
class UnifyBar {
  const UnifyBar(this.x, this.y, this.width, this.height, this.radius);

  final double x;
  final double y;
  final double width;
  final double height;
  final double radius;
}

class UnifyMarkPainter extends CustomPainter {
  const UnifyMarkPainter({this.progress = 1});

  final double progress;

  // ───────────────────────────────────────────────────────────────────────
  // The design, in the 100×100 box it was drawn and approved in.
  //
  // Kept in those numbers rather than converted by hand, exactly as
  // `tool/mark.py` keeps them: this is the record of what was chosen, and
  // re-typing five shapes into master coordinates is five chances to put one
  // of them a pixel out. Change a number here, change it there.
  // ───────────────────────────────────────────────────────────────────────

  /// The sun: round, amber, and the only coloured thing on the mark. It sits
  /// higher than the square dot beside it, which is what makes it read as
  /// rising rather than as the second half of a pair.
  static const Offset sunCentre = Offset(33, 26);
  static const double sunRadius = 9.5;

  /// The bars, and the square dot over the second one.
  static const UnifyBar barLeft = UnifyBar(26, 42, 14, 34, 2.5);
  static const UnifyBar dotRight = UnifyBar(54, 26, 14, 14, 2.5);
  static const UnifyBar barRight = UnifyBar(54, 42, 14, 34, 2.5);

  /// The horizon the two of them stand on.
  static const UnifyBar horizon = UnifyBar(18, 84, 58, 6, 3);

  /// The left-hand column is at full strength and everything to the right of
  /// it is held back, so the eye lands on the sun and the column under it.
  static const double barAlpha = 1;
  static const double quietAlpha = 0.55;
  static const double horizonAlpha = 0.35;

  /// DII's amber. Deliberately not [UColor.now] — see the class comment.
  static const Color sunColour = Color(0xFFFFC600);

  // ───────────────────────────────────────────────────────────────────────
  // Where that sits on the master artwork, which is 1024×1024. The mark is
  // laid out in a 576×576 box at this corner, so `UnifyMark(size: 96)`
  // really is 96px of mark. Taller than it is wide, so its height fills the
  // box and it is centred across it.
  // ───────────────────────────────────────────────────────────────────────
  static const double _box = 576;
  static const Offset _origin = Offset(224, 224);

  // `final` rather than `const`: Dart will not read a field off a const
  // object inside a constant expression, and stating 18 and 90 again here
  // instead is how the two copies of this drawing start to disagree.
  static final double _x0 = horizon.x;
  static final double _x1 = horizon.x + horizon.width;
  static final double _y0 = sunCentre.dy - sunRadius;
  static final double _y1 = horizon.y + horizon.height;

  static final double _scale = _box / (_y1 - _y0);
  static final double _padX = (_box - (_x1 - _x0) * _scale) / 2;

  static double _mx(double value) =>
      _origin.dx + _padX + (value - _x0) * _scale;
  static double _my(double value) => _origin.dy + (value - _y0) * _scale;
  static double _ms(double value) => value * _scale;

  /// A design coordinate on the 1024×1024 master artwork.
  ///
  /// Which is the space `brand/app-icon.svg` and every generated icon are
  /// drawn in, so this is how the claim above — that the painted mark and
  /// the shipped one are the same drawing — gets checked rather than
  /// asserted. See `test/domain/logo_geometry_test.dart`.
  static Offset onMaster(Offset design) =>
      Offset(_mx(design.dx), _my(design.dy));

  /// A design length on that same artwork.
  static double sizeOnMaster(double value) => _ms(value);

  /// How far through [progress] a stage that runs from [from] to [to] is.
  static double _stage(double progress, double from, double to) =>
      ((progress - from) / (to - from)).clamp(0.0, 1.0);

  void _bar(Canvas canvas, UnifyBar bar, double alpha, double grown) {
    if (grown <= 0 || alpha <= 0) {
      return;
    }
    // Grown from its own bottom edge, so a column rises out of the horizon
    // rather than fading in on top of it.
    final double height = _ms(bar.height) * grown;
    final double bottom = _my(bar.y + bar.height);
    final double radius = _ms(bar.radius);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(_mx(bar.x), bottom - height, _ms(bar.width), height),
        Radius.circular(math.min(radius, height / 2)),
      ),
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: alpha),
    );
  }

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

    // The ground arrives first: a column grown over nothing has nowhere to
    // stand, and the horizon is the shortest shape so it is also the
    // quickest to be done with.
    _bar(canvas, horizon, horizonAlpha * _stage(drawn, 0, 0.2), 1);

    // Then the two columns, the near one leading, so the mark assembles in
    // the order a week does rather than all at once.
    _bar(canvas, barLeft, barAlpha, _stage(drawn, 0.12, 0.58));
    _bar(canvas, barRight, quietAlpha, _stage(drawn, 0.26, 0.72));

    // The square dot over the second column.
    _bar(canvas, dotRight, quietAlpha * _stage(drawn, 0.6, 0.82), 1);

    // And the sun last, rising from behind the first column into its place —
    // so the final thing the animation says is "today", which is the thing
    // the app is about.
    final double rising = _stage(drawn, 0.66, 1);
    if (rising > 0) {
      final double from = _my(barLeft.y);
      final double to = _my(sunCentre.dy);
      canvas.drawCircle(
        Offset(_mx(sunCentre.dx), from + (to - from) * rising),
        _ms(sunRadius),
        Paint()..color = sunColour.withValues(alpha: rising),
      );
    }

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
