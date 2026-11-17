import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/config.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/app_release_store.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/domain/app_update.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/features/update/update_blocked_screen.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// The gate in front of the router, through the real router.
///
/// The decision is tested as a function in `app_update_test.dart`. This is the
/// other half: that the decision is actually *wired*, in both directions. A
/// gate that never engages is a feature that does not exist; a gate that
/// engages when it should not is the worst bug this app could ship, because it
/// takes a student's timetable away on the morning of an exam.
void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  /// Pumps the real router with [release] already on disk.
  Future<void> pumpApp(
    WidgetTester tester, {
    AppRelease release = AppRelease.none,
    bool signedIn = true,
  }) async {
    final InMemoryAppReleaseStore store = InMemoryAppReleaseStore();
    await store.write(release);

    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = kPhone * 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          repositoryProvider.overrideWithValue(
            sampleRepository(kFixedNow, signedIn: signedIn),
          ),
          appReleaseStoreProvider.overrideWithValue(store),
        ],
        child: Consumer(
          builder: (BuildContext context, WidgetRef ref, _) =>
              MaterialApp.router(
                theme: buildUnifyTheme(),
                locale: const Locale('en'),
                localizationsDelegates: L.localizationsDelegates,
                supportedLocales: L.supportedLocales,
                routerConfig: ref.watch(routerProvider),
                builder: (BuildContext context, Widget? child) =>
                    DefaultTextStyle(
                      style: UText.body,
                      child: child ?? const SizedBox.shrink(),
                    ),
              ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('nothing published lets a student straight in', (
    WidgetTester tester,
  ) async {
    // The state every phone is in today. If this ever fails, the gate has
    // started blocking on silence.
    await pumpApp(tester);
    expect(find.byType(StudentShell), findsOneWidget);
    expect(find.byType(UpdateBlockedScreen), findsNothing);
  });

  testWidgets('a floor this build is above lets them in too', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      release: const AppRelease(minimum: '0.1.0', latest: '9.9.9'),
    );
    expect(find.byType(StudentShell), findsOneWidget);
  });

  testWidgets('a floor above this build stops at the update screen', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, release: const AppRelease(minimum: '99.0.0'));

    expect(find.byType(UpdateBlockedScreen), findsOneWidget);
    expect(
      find.byType(StudentShell),
      findsNothing,
      reason: 'a build the portal has locked out must not reach a timetable',
    );
  });

  testWidgets('and stops a signed-out one before the sign-in form', (
    WidgetTester tester,
  ) async {
    // Signing in would only sync and arrive back here, so the form is not
    // the place to find out.
    await pumpApp(
      tester,
      release: const AppRelease(minimum: '99.0.0'),
      signedIn: false,
    );
    expect(find.byType(UpdateBlockedScreen), findsOneWidget);
  });

  testWidgets("it says the portal's own reason where there is one", (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      release: const AppRelease(
        minimum: '99.0.0',
        message: 'The attendance register moved on 1 December.',
      ),
    );
    expect(
      find.text('The attendance register moved on 1 December.'),
      findsOneWidget,
    );
    // And both version numbers, so a student who has just updated can say
    // which build they are actually on.
    expect(find.textContaining(UnifyConfig.versionLabel), findsOneWidget);
  });

  testWidgets('with no link published it names the store instead', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, release: const AppRelease(minimum: '99.0.0'));
    // A button that cannot do anything is worse than a sentence that can.
    expect(find.text('Update Unify'), findsNothing);
    expect(find.textContaining('update Unify'), findsOneWidget);
  });
}
