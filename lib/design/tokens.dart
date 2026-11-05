import 'package:flutter/animation.dart';

/// Colour tokens.
///
/// Unify is **always dark** — there is no light theme and no toggle.
///
/// Colour always means something: amber is *now*, blue is *next*. Nothing else
/// in the app is coloured. Hierarchy comes from size, weight and opacity.
abstract final class UColor {
  /// What is happening now, or today.
  static const Color now = Color(0xFFFFB547);

  /// What is coming next.
  static const Color next = Color(0xFF5CB8FF);

  /// True black — perfect on the OLED panels most phones ship with.
  static const Color bg = Color(0xFF000000);

  /// Cards, lesson rows, list groups.
  static const Color surface = Color(0xFF1C1C1E);

  /// Sheets, inputs, selected states.
  static const Color surfaceRaised = Color(0xFF2C2C2E);

  /// Pressed states, inactive toggles.
  static const Color surfaceHighest = Color(0xFF3A3A3C);

  /// 1px separators and outlines. White at 8%.
  static const Color hairline = Color(0x14FFFFFF);

  static const Color textPrimary = Color(0xFFF5F5F7);

  /// Details and meta text. `#EBEBF5` at 60%.
  static const Color textSecondary = Color(0x99EBEBF5);

  /// Hints and past lessons. `#EBEBF5` at 30%.
  static const Color textTertiary = Color(0x4DEBEBF5);

  /// Only "Cancelled" and destructive actions. Never decoration.
  static const Color danger = Color(0xFFFF453A);

  /// Safe — and the one green in the app outside the subject palette, which it
  /// is taken from.
  ///
  /// `docs/architecture.md` gives colour one job each and leaves no room for a third
  /// signal, so this exists for exactly one thing: the absence figure on
  /// Profile, which runs green → amber → red as a student approaches the limit
  /// past which they can be barred from exams. A three-zone scale earns its
  /// colours there in a way it does not on a list of marks or a week of
  /// lessons, because the number means nothing without knowing which zone it
  /// is in — and, since it tells a student where they stand, the standing
  /// note under that figure, which is the same signal in words. Nothing else
  /// may use it. See `docs/architecture.md`.
  static const Color safe = Color(0xFF7DDBA3);

  /// Text sitting on a filled amber or blue button.
  static const Color onBrand = Color(0xFF000000);

  /// The track behind a progress ring. White at 10%.
  static const Color ringTrack = Color(0x1AFFFFFF);

  /// A tinted chip's background: its brand colour at 14%.
  static Color tint(Color brand) => brand.withValues(alpha: 0.14);

  /// Past lessons fade to 40%.
  static const double pastOpacity = 0.4;

  /// The ambient glow behind the Today header never exceeds this.
  static const double ambientOpacity = 0.18;

  /// Muted, deliberately low-chroma. A subject's colour is used **only** as a
  /// 3px bar on its row and a 6px dot — never as a background, never as text.
  static const List<Color> subjectPalette = <Color>[
    Color(0xFFFFB547),
    Color(0xFF5CB8FF),
    Color(0xFF7DDBA3),
    Color(0xFFFF8A80),
    Color(0xFFFFD86B),
    Color(0xFF6ED3CF),
    Color(0xFFF59EC4),
    Color(0xFFB8C4D6),
  ];

  /// A stable colour for [subject], so the same subject always looks the same.
  ///
  /// FNV-1a over the trimmed, case-folded name: small, stable across runs and
  /// platforms, and well spread for short strings.
  static Color forSubject(String subject) {
    var hash = 0x811c9dc5;
    for (final int unit in subject.trim().toLowerCase().codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    return subjectPalette[hash % subjectPalette.length];
  }
}

/// Spacing, on a 4pt grid. Everything sits on it.
abstract final class USpace {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s56 = 56;

  /// Screen side margins.
  static const double screenX = 20;

  /// The smallest touch target we ship.
  static const double minTouch = 48;
}

/// Corner radii. Continuous ("squircle") corners everywhere — see [USquircle].
abstract final class URadius {
  static const double chip = 10;
  static const double input = 14;
  static const double button = 18;
  static const double card = 22;
  static const double sheetTop = 28;
}

/// Motion. Spring physics, never linear and never cartoon-bouncy.
abstract final class UMotion {
  /// The everyday feel: fast out, soft settle.
  static const Duration standard = Duration(milliseconds: 350);

  /// Sheets are a little more deliberate.
  static const Duration sheet = Duration(milliseconds: 450);

  /// Press feedback and other small acknowledgements.
  static const Duration quick = Duration(milliseconds: 180);

  /// One step of a staggered list entry.
  static const Duration stagger = Duration(milliseconds: 30);

  /// The logo draw on the welcome screen.
  static const Duration logoDraw = Duration(milliseconds: 900);

  /// An iOS-like ease-out used wherever a real simulation would be overkill.
  static const Cubic easeOut = Cubic(0.22, 1, 0.36, 1);

  /// Barely under-damped, so things settle with life but never bounce.
  static final SpringDescription spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 380,
    ratio: 0.9,
  );

  /// Critically damped — for presses, which must never overshoot.
  static final SpringDescription press = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 600,
  );

  /// How far a pressed surface shrinks.
  static const double pressScale = 0.97;
}

/// Background blur. Allowed **only** on the tab bar, sheets and the collapsed
/// top bar — never as decoration.
abstract final class UBlur {
  static const double sigma = 24;

  /// What sits behind the blur.
  static Color scrim(Color base) => base.withValues(alpha: 0.72);
}
