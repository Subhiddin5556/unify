import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/profile/privacy_screen.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// The privacy policy, reachable from inside the app.
///
/// **This is a Google Play requirement, not a nicety.** Play's User Data
/// policy asks for the policy in the Play Console *and* "within the app
/// itself", of every app, including one that collects nothing — and an upload
/// without it is rejected. So "a student can get to it from Profile" is
/// tested the way any other promise to a shop is tested: by walking there.
void main() {
  setUpAll(loadUnifyFonts);

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = kPhone * 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          repositoryProvider.overrideWithValue(sampleRepository(kFixedNow)),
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

  Future<void> openIt(WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Privacy policy'), 400);
    await tester.ensureVisible(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
  }

  testWidgets('Profile has a row for it, and the row opens it', (
    WidgetTester tester,
  ) async {
    await openIt(tester);
    expect(find.byType(PrivacyScreen), findsOneWidget);
  });

  testWidgets('it answers the four things Play asks a policy to answer', (
    WidgetTester tester,
  ) async {
    await openIt(tester);

    final L l10n = L.of(tester.element(find.byType(PrivacyScreen)));

    // What data is held, and where.
    expect(find.text(l10n.privacyKeepsTitle), findsOneWidget);
    expect(l10n.privacyKeepsBody, contains('keystore'));

    // Who it is shared with, and how it travels.
    expect(find.text(l10n.privacySendsTitle), findsOneWidget);
    expect(l10n.privacySendsBody, contains('HTTPS'));
    expect(l10n.privacySendsBody, contains('portal.dii.tj'));

    // Retention and deletion.
    expect(find.text(l10n.privacyDeleteTitle), findsOneWidget);
    expect(l10n.privacyDeleteBody, contains('Sign out'));
  });

  testWidgets('and the way back out works', (WidgetTester tester) async {
    // A policy a student cannot leave is its own kind of dark pattern, and
    // this screen is pushed rather than routed, so the back arrow is the only
    // way off it.
    await openIt(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsNothing);
  });
}
