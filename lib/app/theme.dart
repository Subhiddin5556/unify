import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../design/typography.dart';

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
