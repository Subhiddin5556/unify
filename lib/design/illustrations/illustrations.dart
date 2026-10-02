import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../tokens.dart';

/// Small illustrations for empty and special states, drawn in code.
///
/// Readme §4.6: only white and the two brand colours, nothing stock, no clip-art
/// and no emoji. They are quiet on purpose — a free day should feel like a
/// pleasant fact, not an error.
class UIllustration extends StatelessWidget {
  const UIllustration._(this._painter, {this.size = 96});

  /// A crescent moon with two stars — nothing on, time to rest.
  /// Used for the weekend and for "no classes tomorrow".
  const UIllustration.moon({double size = 96})
    : this._(const _MoonPainter(), size: size);

  /// A low sun over a horizon — a free day in the middle of the week.
  const UIllustration.sun({double size = 96})
    : this._(const _SunPainter(), size: size);

  /// A pennant — a university holiday.
  const UIllustration.pennant({double size = 96})
    : this._(const _PennantPainter(), size: size);

  /// A dotted run with the marker at the start — the semester hasn't begun.
  const UIllustration.semesterAhead({double size = 96})
    : this._(const _SemesterPainter(atStart: true), size: size);

  /// The same run with the marker at the end — the semester is over.
  const UIllustration.semesterDone({double size = 96})
    : this._(const _SemesterPainter(atStart: false), size: size);

  final CustomPainter _painter;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _painter),
    ),
  );
}

const Color _white = UColor.textPrimary;

void _star(Canvas canvas, Offset centre, double radius, Color color) {
  final Path path = Path();
  // A four-pointed star: concave sides, so it reads as a sparkle not a blob.
  for (int i = 0; i < 8; i++) {
    final double angle = -math.pi / 2 + i * math.pi / 4;
    final double r = i.isEven ? radius : radius * 0.34;
    final Offset point = centre + Offset(math.cos(angle), math.sin(angle)) * r;
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  path.close();
  canvas.drawPath(path, Paint()..color = color);
}

class _MoonPainter extends CustomPainter {
  const _MoonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final Offset centre = Offset(s * 0.44, s * 0.54);
    final double radius = s * 0.30;

    // A crescent is one disc minus another, offset up and to the right.
    final Path full = Path()
      ..addOval(Rect.fromCircle(center: centre, radius: radius));
    final Path bite = Path()
      ..addOval(
        Rect.fromCircle(
          center: centre + Offset(radius * 0.62, -radius * 0.34),
          radius: radius * 0.94,
        ),
      );
    canvas.drawPath(
      Path.combine(ui.PathOperation.difference, full, bite),
      Paint()..color = _white,
    );

    _star(canvas, Offset(s * 0.76, s * 0.26), s * 0.075, UColor.now);
    _star(canvas, Offset(s * 0.86, s * 0.50), s * 0.048, UColor.next);
  }

  @override
  bool shouldRepaint(_MoonPainter oldDelegate) => false;
}

class _SunPainter extends CustomPainter {
  const _SunPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final double horizon = s * 0.66;
    final Offset centre = Offset(s * 0.5, horizon);
    final double radius = s * 0.22;

    // Half a sun, resting on the horizon.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, s, horizon));
    canvas.drawCircle(centre, radius, Paint()..color = UColor.now);
    canvas.restore();

    final Paint stroke = Paint()
      ..color = _white
      ..strokeWidth = s * 0.028
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(s * 0.14, horizon),
      Offset(s * 0.86, horizon),
      stroke,
    );

    // Three rays, fanning out from the sun.
    final Paint ray = Paint()
      ..color = UColor.now
      ..strokeWidth = s * 0.028
      ..strokeCap = StrokeCap.round;
    for (final double angle in <double>[
      -math.pi * 0.86,
      -math.pi * 0.5,
      -math.pi * 0.14,
    ]) {
      final Offset direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        centre + direction * (radius * 1.34),
        centre + direction * (radius * 1.78),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_SunPainter oldDelegate) => false;
}

class _PennantPainter extends CustomPainter {
  const _PennantPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final double staffX = s * 0.30;

    canvas.drawLine(
      Offset(staffX, s * 0.18),
      Offset(staffX, s * 0.84),
      Paint()
        ..color = _white
        ..strokeWidth = s * 0.034
        ..strokeCap = StrokeCap.round,
    );

    // A pennant with a swallowtail notch, so it reads as a flag at any size.
    final Path flag = Path()
      ..moveTo(staffX, s * 0.22)
      ..lineTo(s * 0.80, s * 0.34)
      ..lineTo(s * 0.68, s * 0.44)
      ..lineTo(s * 0.80, s * 0.54)
      ..lineTo(staffX, s * 0.54)
      ..close();
    canvas.drawPath(flag, Paint()..color = UColor.now);

    _star(canvas, Offset(s * 0.78, s * 0.72), s * 0.06, UColor.next);
  }

  @override
  bool shouldRepaint(_PennantPainter oldDelegate) => false;
}

class _SemesterPainter extends CustomPainter {
  const _SemesterPainter({required this.atStart});

  /// True draws the marker at the beginning of the run, false at the end.
  final bool atStart;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final double y = s * 0.5;
    final double left = s * 0.16;
    final double right = s * 0.84;

    // A dashed run of weeks.
    final Paint dash = Paint()
      ..color = _white.withValues(alpha: 0.28)
      ..strokeWidth = s * 0.03
      ..strokeCap = StrokeCap.round;
    const int segments = 6;
    final double span = (right - left) / segments;
    for (int i = 0; i < segments; i++) {
      final double x0 = left + i * span;
      canvas.drawLine(Offset(x0, y), Offset(x0 + span * 0.5, y), dash);
    }

    final Offset marker = Offset(atStart ? left : right, y);
    canvas.drawCircle(
      marker,
      s * 0.10,
      Paint()..color = atStart ? UColor.now : UColor.next,
    );
  }

  @override
  bool shouldRepaint(_SemesterPainter oldDelegate) =>
      oldDelegate.atStart != atStart;
}
