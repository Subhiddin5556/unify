import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../design/typography.dart';

/// iOS scrolling, on every platform.
///
/// Android's default physics clamp: the list simply stops at the top, and the
/// system draws a stretch or a glow to say so. Nothing in Unify is built for
/// that. Pull-to-refresh is a `CupertinoSliverRefreshControl`, which only ever
/// appears in the space an *overscroll* opens, and the photo header on Profile
/// stretches on the same gesture — so on Android both were dead: the finger
/// moved, the list did not, and nothing happened.
///
/// Bouncing physics everywhere is what `docs/design-system.md` already asks
/// for in every other respect ("look and feel like Apple's own team designed
/// it", down to Cupertino page transitions on Android), and it is what makes a
/// pull mean the same thing on both phones. Material's own overscroll
/// indicator goes with it: with bouncing physics it would be a second answer
/// to the same gesture.
class UnifyScrollBehavior extends MaterialScrollBehavior {
  const UnifyScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: RangeMaintainingScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Unify's theme.
///
/// `MaterialApp` is used only for its plumbing — `Navigator`, `Overlay`,
/// `MediaQuery`, `Localizations` — which the whole ecosystem expects. Every one
/// of its *visual* defaults is switched off here: no ripples, no highlights, no
/// Material surfaces. The app's look comes from `lib/design/`, and screens
/// build their own components rather than reaching for Material ones.
///
/// There is deliberately no light theme. Unify is always dark.
ThemeData buildUnifyTheme() {
  final ThemeData base = ThemeData.dark(useMaterial3: true);

  return base.copyWith(
    scaffoldBackgroundColor: UColor.bg,
    canvasColor: UColor.bg,
    colorScheme: base.colorScheme.copyWith(
      brightness: Brightness.dark,
      primary: UColor.now,
      onPrimary: UColor.onBrand,
      secondary: UColor.next,
      onSecondary: UColor.onBrand,
      surface: UColor.bg,
      onSurface: UColor.textPrimary,
      error: UColor.danger,
      outline: UColor.hairline,
    ),

    // No Material ripples anywhere. Press feedback is UPressable's scale + dim.
    splashFactory: NoSplash.splashFactory,
    splashColor: const Color(0x00000000),
    highlightColor: const Color(0x00000000),
    hoverColor: const Color(0x00000000),

    // iOS-style page transitions. The Android system back gesture still works,
    // because this only changes how the route is drawn, not how it is popped.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),

    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: UColor.now,
      scaffoldBackgroundColor: UColor.bg,
      applyThemeToAll: true,
    ),

    // Mapped so that any stray Material text still lands on our scale rather
    // than on Roboto.
    textTheme: TextTheme(
      displayLarge: UText.largeTitle,
      displayMedium: UText.title1,
      displaySmall: UText.title2,
      headlineLarge: UText.title1,
      headlineMedium: UText.title2,
      headlineSmall: UText.title3,
      titleLarge: UText.title3,
      titleMedium: UText.headline,
      titleSmall: UText.subheadline,
      bodyLarge: UText.body,
      bodyMedium: UText.callout,
      bodySmall: UText.subheadline,
      labelLarge: UText.headline,
      labelMedium: UText.footnote,
      labelSmall: UText.caption1,
    ),

    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: UColor.now,
      selectionColor: Color(0x33FFB547),
      selectionHandleColor: UColor.now,
    ),
  );
}
