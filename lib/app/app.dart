import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/tokens.dart';
import '../design/typography.dart';
import '../l10n/app_localizations.dart';
import 'reminder_sync.dart';
import 'router.dart';
import 'theme.dart';
import 'widget_launch.dart';

/// The root of the app.
class UnifyApp extends ConsumerWidget {
  const UnifyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Unify',
      debugShowCheckedModeBanner: false,
      theme: buildUnifyTheme(),
      // Overscroll on both platforms: pull-to-refresh and the photo header on
      // Profile are both built on it. See [UnifyScrollBehavior].
      scrollBehavior: const UnifyScrollBehavior(),
      // Always dark. There is no light theme and no system-following mode.
      darkTheme: buildUnifyTheme(),
      themeMode: ThemeMode.dark,
      localizationsDelegates: L.localizationsDelegates,
      supportedLocales: L.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      // Unify's screens have no Scaffold or Material ancestor, so nothing else
      // supplies a DefaultTextStyle. Without this, a Text with no explicit style
      // falls back to Flutter's error style — yellow double underlines.
      builder: (BuildContext context, Widget? child) => DefaultTextStyle(
        style: UText.body,
        child: ColoredBox(
          color: UColor.bg,
          // Both inside the builder, so they sit under Localizations — one so
          // it can read the words the notifications are written in, the other
          // so a widget tap has a router to navigate with.
          child: WidgetLaunch(
            child: ReminderSync(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }
}
