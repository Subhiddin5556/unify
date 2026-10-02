import 'package:flutter/material.dart';

import '../design/logo.dart';
import '../design/tokens.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';

/// The root of the app.
class UnifyApp extends StatelessWidget {
  const UnifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Unify',
      debugShowCheckedModeBanner: false,
      theme: buildUnifyTheme(),
      // Always dark. There is no light theme and no system-following mode.
      darkTheme: buildUnifyTheme(),
      themeMode: ThemeMode.dark,
      localizationsDelegates: L.localizationsDelegates,
      supportedLocales: L.supportedLocales,
      home: const _Placeholder(),
    );
  }
}

/// Stands in until the welcome screen lands in phase 2.
class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: UColor.bg,
    child: Center(child: UnifyLockup(markSize: 112)),
  );
}
