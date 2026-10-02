import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/l10n/app_localizations.dart';

/// Loads the bundled Inter faces into the test binding.
///
/// Without this, every test renders text as blank boxes, which makes widget
/// tests pass while looking like nothing and makes rendered previews useless.
/// The files are read straight from disk because tests have no asset bundle.
Future<void> loadUnifyFonts() async {
  const Map<String, List<String>> families = <String, List<String>>{
    'Inter': <String>[
      'Inter-Regular.ttf',
      'Inter-Medium.ttf',
      'Inter-SemiBold.ttf',
      'Inter-Bold.ttf',
    ],
    'InterDisplay': <String>[
      'InterDisplay-SemiBold.ttf',
      'InterDisplay-Bold.ttf',
    ],
    // Loading these proves the vendored codepoints match the font: a wrong one
    // renders as a tofu box rather than failing.
    'Phosphor': <String>['Phosphor.ttf'],
    'PhosphorFill': <String>['Phosphor-Fill.ttf'],
  };

  for (final MapEntry<String, List<String>> family in families.entries) {
    final FontLoader loader = FontLoader(family.key);
    for (final String file in family.value) {
      final Uint8List bytes = File('assets/fonts/$file').readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// A typical phone, in logical pixels.
const Size kPhone = Size(390, 844);

/// Pumps [child] inside the real app theme and localisations.
///
/// Tests exercise the same `ThemeData` the app ships, so a theme regression
/// shows up here rather than on a phone.
Future<void> pumpUnify(
  WidgetTester tester,
  Widget child, {
  Size size = kPhone,
  double devicePixelRatio = 2,
}) async {
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = size * devicePixelRatio;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildUnifyTheme(),
      locale: const Locale('en'),
      localizationsDelegates: L.localizationsDelegates,
      supportedLocales: L.supportedLocales,
      // Matches UnifyApp: no Scaffold anywhere, so the default text style has to
      // come from here or Flutter uses its yellow-underlined error style.
      builder: (BuildContext context, Widget? inner) => DefaultTextStyle(
        style: UText.body,
        child: inner ?? const SizedBox.shrink(),
      ),
      home: child,
    ),
  );
}
