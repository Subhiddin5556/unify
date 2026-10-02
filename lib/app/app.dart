import 'package:flutter/material.dart';

import '../design/logo.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../features/gallery/design_gallery.dart';
import '../l10n/app_localizations.dart';
import 'config.dart';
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
      // Unify's screens have no Scaffold or Material ancestor, so nothing else
      // supplies a DefaultTextStyle. Without this, a Text with no explicit style
      // falls back to Flutter's error style — yellow double underlines.
      builder: (BuildContext context, Widget? child) => DefaultTextStyle(
        style: UText.body,
        child: child ?? const SizedBox.shrink(),
      ),
      // Until the welcome screen lands in phase 2, demo builds open the
      // Design Gallery so the system can be reviewed on a real phone.
      home: UnifyConfig.demo ? const DesignGallery() : const _Opening(),
    );
  }
}

/// Stands in until the welcome screen lands in phase 2.
class _Opening extends StatelessWidget {
  const _Opening();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: UColor.bg,
    child: Center(child: UnifyLockup(markSize: 112)),
  );
}
