import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/app/widget_launch.dart';
import 'package:unify/design/components/tab_bar.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';
import 'package:unify/services/widget/widget_bridge.dart';

import '../support/unify_test_app.dart';

/// Tapping a home screen widget, and what the router does with it.
///
/// This is the bug this file exists for. Tapping the widget used to open
/// "Page not found": Jetpack Glance stamps a synthetic
/// `glance-action:CALLBACK?appWidgetId=…` URI on any widget launch intent that
/// has no data of its own, to keep its `PendingIntent`s distinct, and Flutter's
/// deep linking — which defaults to *on* — handed that string to go_router as a
/// location. Two things changed: the widgets now carry a URI somebody wrote and
/// the app reads it explicitly, and the router answers anything it does not
/// recognise by going home rather than by showing an error.
///
/// Both halves are tested here, because either one alone would have fixed the
/// symptom and left the other able to bring it back.
Future<GoRouter> _pumpRouter(WidgetTester tester) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = kPhone * 2;
  addTearDown(tester.view.reset);

  late GoRouter router;
  await tester.pumpWidget(
    demoScope(
      now: kFixedNow,
      child: Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? _) {
          router = ref.watch(routerProvider);
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: buildUnifyTheme(),
            locale: const Locale('en'),
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            routerConfig: router,
            builder: (BuildContext context, Widget? child) => DefaultTextStyle(
              style: UText.body,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return router;
}

/// Which tab the shell has selected.
int _selectedTab(WidgetTester tester) =>
    tester.widget<UTabBar>(find.byType(UTabBar)).index;

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  group('the URI a widget sends', () {
    test('opens Today', () {
      for (final String uri in <String>[
        WidgetLaunchUri.fromNow,
        WidgetLaunchUri.fromToday,
      ]) {
        expect(routeForWidgetUri(Uri.parse(uri)), Routes.scheduleToday);
      }
    });

    test('carries the marker `home_widget` looks for on iOS', () {
      // Without it the iOS plugin does not recognise the launch URL as its
      // own, `initiallyLaunchedFromHomeWidget` answers nil, and a cold start
      // from a widget lands wherever the app happened to be.
      for (final String uri in <String>[
        WidgetLaunchUri.fromNow,
        WidgetLaunchUri.fromToday,
      ]) {
        expect(
          Uri.parse(uri).queryParameters.containsKey(WidgetLaunchUri.marker),
          isTrue,
          reason: '$uri has no ${WidgetLaunchUri.marker} parameter',
        );
      }
    });

    test('tells the two widgets apart, so their intents do', () {
      // Android compares `PendingIntent`s on their data and ignores their
      // extras, so two widgets sharing a URI would share a tap target.
      expect(WidgetLaunchUri.fromNow, isNot(WidgetLaunchUri.fromToday));
    });

    test('anything else opens the home screen rather than an error', () {
      for (final String uri in <String>[
        // What Glance used to send, and what go_router could not match.
        'glance-action:CALLBACK?appWidgetId=13&viewId=2131231049',
        // An older widget still on a home screen after an update.
        'unify://widget/schedule/week',
        // Some other app's.
        'https://example.com/schedule/today',
        // What the plugin hands over when the native side sent `true`.
        '',
      ]) {
        expect(routeForWidgetUri(Uri.parse(uri)), Routes.home);
      }
    });
  });

  group('the router', () {
    testWidgets('has a route for the widgets, and it lands on Today', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await _pumpRouter(tester);

      router.go(Routes.scheduleToday);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(StudentShell), findsOne);
      expect(_selectedTab(tester), StudentShell.todayTab);
      expect(find.textContaining('no routes for location'), findsNothing);
    });

    testWidgets('and lands on Today again however often it is tapped', (
      WidgetTester tester,
    ) async {
      // The bug as reported: "when you click countdown it should direct you to
      // the today screen no matter where you left off".
      //
      // The first tap worked and every one after it did nothing, because the
      // router was already sitting at `/schedule/today` and a `go` to the
      // location you are already at changes no location, rebuilds no page and
      // leaves the shell's `State` — which is the thing that remembers the tab
      // — exactly as the student left it.
      final GoRouter router = await _pumpRouter(tester);

      // Exactly the two calls `WidgetLaunch._open` makes. Driving the plugin
      // itself would mean standing up its event channel; what is under test
      // here is the shell's answer, not the channel.
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(StudentShell)),
        listen: false,
      );
      Future<void> tapTheWidget() async {
        router.go(Routes.scheduleToday);
        container.read(tabRequestProvider.notifier).ask(StudentShell.todayTab);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      await tapTheWidget();
      expect(_selectedTab(tester), StudentShell.todayTab);

      // The student wanders off to Profile, as they do.
      await tester.tap(find.text('Profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_selectedTab(tester), isNot(StudentShell.todayTab));

      await tapTheWidget();
      expect(
        _selectedTab(tester),
        StudentShell.todayTab,
        reason: 'the second tap has to land as squarely as the first',
      );

      // And a third, from the Week tab, because once is not a pattern.
      await tester.tap(find.text('Week'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tapTheWidget();
      expect(_selectedTab(tester), StudentShell.todayTab);
    });

    testWidgets('answers a location it has never heard of by going home', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await _pumpRouter(tester);

      router.go('glance-action:CALLBACK?appWidgetId=13&viewId=2131231049');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // The shell, not go_router's error screen — which draws the exception
      // itself, so the words it would use are what this looks for.
      expect(find.byType(StudentShell), findsOne);
      expect(find.textContaining('no routes for location'), findsNothing);
      expect(find.textContaining('Page Not Found'), findsNothing);
    });

    testWidgets('and still sends a stranger to the sign-in screen', (
      WidgetTester tester,
    ) async {
      // Going home must not become a way around the session check.
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = kPhone * 2;
      addTearDown(tester.view.reset);

      late GoRouter router;
      await tester.pumpWidget(
        demoScope(
          now: kFixedNow,
          signedIn: false,
          child: Consumer(
            builder: (BuildContext context, WidgetRef ref, Widget? _) {
              router = ref.watch(routerProvider);
              return MaterialApp.router(
                debugShowCheckedModeBanner: false,
                theme: buildUnifyTheme(),
                locale: const Locale('en'),
                localizationsDelegates: L.localizationsDelegates,
                supportedLocales: L.supportedLocales,
                routerConfig: router,
                builder: (BuildContext context, Widget? child) =>
                    DefaultTextStyle(
                      style: UText.body,
                      child: child ?? const SizedBox.shrink(),
                    ),
              );
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      router.go(Routes.scheduleToday);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(StudentShell), findsNothing);
      expect(router.state.matchedLocation, Routes.signIn);
    });
  });
}
