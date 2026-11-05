import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'tokens.dart';

/// The two bundled families. Apple's SF Pro is licensed only for Apple
/// platforms, so Unify uses Inter — the closest open-source match — and uses it
/// the way Apple uses SF. The files ship in `assets/fonts/`; nothing is ever
/// downloaded at runtime.
abstract final class UFont {
  static const String text = 'Inter';
  static const String display = 'InterDisplay';
}

/// Tracking tightens as size grows, following Inter's dynamic metrics:
///
/// ```
/// letterSpacing = size × (−0.0223 + 0.185 × e^(−0.1745 × size))
/// ```
///
/// That is about −0.74 at 34px, −0.22 at 17px and 0 at 12px.
double trackingFor(double size) =>
    size * (-0.0223 + 0.185 * math.exp(-0.1745 * size));

/// Inter Display is drawn tighter already, so it takes half the tracking.
double _displayTracking(double size) => trackingFor(size) / 2;

/// Digits that never jump: every time, date, countdown and room number uses
/// these, so a ticking clock doesn't shuffle the layout around it.
const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

/// The type scale. Sizes and line heights are written as `lineHeight / size`,
/// so a style reads the way it was specified rather than the way Flutter
/// wants it.
///
/// Every style sets `inherit: false`, so it is complete on its own and merges
/// with nothing. That matters here: Unify's screens deliberately have no
/// `Scaffold` or `Material` ancestor, and without a `DefaultTextStyle` Flutter
/// falls back to its error style — yellow double underlines — which an
/// inheriting style would quietly pick up.
abstract final class UText {
  static final TextStyle largeTitle = TextStyle(
    inherit: false,
    fontFamily: UFont.display,
    fontSize: 34,
    height: 41 / 34,
    fontWeight: FontWeight.w700,
    letterSpacing: _displayTracking(34),
    color: UColor.textPrimary,
  );

  static final TextStyle title1 = TextStyle(
    inherit: false,
    fontFamily: UFont.display,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: _displayTracking(28),
    color: UColor.textPrimary,
  );

  static final TextStyle title2 = TextStyle(
    inherit: false,
    fontFamily: UFont.display,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    letterSpacing: _displayTracking(22),
    color: UColor.textPrimary,
  );

  static final TextStyle title3 = TextStyle(
    inherit: false,
    fontFamily: UFont.display,
    fontSize: 20,
    height: 25 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: _displayTracking(20),
    color: UColor.textPrimary,
  );

  static final TextStyle headline = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w600,
    letterSpacing: trackingFor(17),
    color: UColor.textPrimary,
  );

  static final TextStyle body = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w400,
    letterSpacing: trackingFor(17),
    color: UColor.textPrimary,
  );

  static final TextStyle callout = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: trackingFor(16),
    color: UColor.textPrimary,
  );

  static final TextStyle subheadline = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w400,
    letterSpacing: trackingFor(15),
    color: UColor.textPrimary,
  );

  static final TextStyle footnote = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    letterSpacing: trackingFor(13),
    color: UColor.textPrimary,
  );

  static final TextStyle caption1 = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: trackingFor(12),
    color: UColor.textPrimary,
  );

  static final TextStyle caption2 = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 11,
    height: 13 / 11,
    fontWeight: FontWeight.w500,
    letterSpacing: trackingFor(11),
    color: UColor.textPrimary,
  );

  /// The big "in 25 min" on the Today hero.
  static final TextStyle countdown = TextStyle(
    inherit: false,
    fontFamily: UFont.display,
    fontSize: 44,
    height: 48 / 44,
    fontWeight: FontWeight.w600,
    letterSpacing: _displayTracking(44),
    fontFeatures: _tabular,
    color: UColor.textPrimary,
  );

  /// NOW, NEXT, TOMORROW, WHAT CHANGED — and the date on Today.
  ///
  /// These are the **only uppercase text in the app**. Callers uppercase the
  /// string themselves; this is just the style.
  static const TextStyle eyebrow = TextStyle(
    inherit: false,
    fontFamily: UFont.text,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    color: UColor.textSecondary,
  );
}

/// Adds tabular figures to any style — for times, dates, countdowns and rooms.
extension UTabularFigures on TextStyle {
  TextStyle get tabular => copyWith(fontFeatures: _tabular);
}
