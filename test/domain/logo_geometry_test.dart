import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/logo.dart';

/// The mark on screen against the mark in the icons.
///
/// `lib/design/logo.dart` and `tool/mark.py` draw the same five shapes from
/// the same hundred-unit numbers, and the comment in each of them says the
/// two can never drift apart. That was a promise rather than a fact: the
/// Dart is hand-written and the Python generates every launcher icon, splash
/// bitmap and App Store asset, and nothing compared them.
///
/// So this reads what the generator actually wrote — `brand/logo-mark.svg`,
/// in master coordinates, which is what both platforms are rasterised from —
/// and checks the painter would put every shape in the same place.
///
/// **If this fails, one of the two was changed alone.** Re-run the
/// generators (`tool/make_brand.py`, then the per-platform ones) after a
/// change to `tool/mark.py`, or bring `logo.dart` back into line.
void main() {
  late List<String> paths;

  setUpAll(() {
    final String svg = File('brand/logo-mark.svg').readAsStringSync();
    paths = RegExp(r'<path d="([^"]+)"([^/]*)/>')
        .allMatches(svg)
        .map((RegExpMatch m) => '${m.group(1)}|${m.group(2)}')
        .toList();
  });

  /// `402.286` — the generator trims trailing zeros and writes three places.
  String n(double value) =>
      value.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(
        RegExp(r'\.$'),
        '',
      );

  test('the generator wrote five shapes, in the painter order', () {
    expect(paths, hasLength(5));
  });

  test('each bar starts where the painter would start it', () {
    const List<(UnifyBar, int)> bars = <(UnifyBar, int)>[
      (UnifyMarkPainter.horizon, 0),
      (UnifyMarkPainter.barLeft, 1),
      (UnifyMarkPainter.dotRight, 2),
      (UnifyMarkPainter.barRight, 3),
    ];

    for (final (UnifyBar bar, int index) in bars) {
      final Offset corner = UnifyMarkPainter.onMaster(Offset(bar.x, bar.y));
      final double radius = UnifyMarkPainter.sizeOnMaster(bar.radius);
      final double width = UnifyMarkPainter.sizeOnMaster(bar.width);

      // `M{x + r},{y} h{w - 2r}` — the generator's own first two commands.
      expect(
        paths[index],
        startsWith('M${n(corner.dx + radius)},${n(corner.dy)} '
            'h${n(width - 2 * radius)} '),
        reason: 'shape $index is in a different place in the two files',
      );
    }
  });

  test('the sun is the same circle in the same spot', () {
    final Offset centre = UnifyMarkPainter.onMaster(
      UnifyMarkPainter.sunCentre,
    );
    final double radius = UnifyMarkPainter.sizeOnMaster(
      UnifyMarkPainter.sunRadius,
    );

    expect(
      paths[4],
      startsWith('M${n(centre.dx - radius)},${n(centre.dy)} '
          'a${n(radius)},${n(radius)} '),
    );
  });

  test('and it is DII amber, which is the point of the mark', () {
    // `#FFC600`, the university's value — not the app's `#FFB547`. The two
    // are close enough that a slip between them reads as a mistake.
    expect(paths[4], contains('fill="#FFC600"'));
    expect(
      UnifyMarkPainter.sunColour,
      const Color(0xFFFFC600),
      reason: 'the painted sun and the drawn one are different ambers',
    );
  });

  test('the three strengths of white survive the round trip', () {
    expect(paths[0], contains('opacity="0.35"'));
    expect(UnifyMarkPainter.horizonAlpha, 0.35);

    // The left column is full strength, so the generator writes no opacity
    // at all — which is the case a sloppy test would pass by accident.
    expect(paths[1], isNot(contains('opacity')));
    expect(UnifyMarkPainter.barAlpha, 1);

    expect(paths[2], contains('opacity="0.55"'));
    expect(paths[3], contains('opacity="0.55"'));
    expect(UnifyMarkPainter.quietAlpha, 0.55);
  });

  test('the icon stands on DII navy, and only the icon', () {
    final String icon = File('brand/app-icon.svg').readAsStringSync();
    expect(icon, contains('fill="#07294D"'));

    // The splash and the sign-in screen draw on the app's own black. A navy
    // flash followed by a black app is a seam.
    final String bare = File('brand/logo-mark.svg').readAsStringSync();
    expect(bare, isNot(contains('07294D')));
  });
}
