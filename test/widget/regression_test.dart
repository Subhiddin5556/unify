import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/demo/demo_repository.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/design/components/text_field.dart';
import 'package:unify/design/icons.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// Bugs found by running the app on a real phone, kept fixed.
///
/// Neither of these could be caught by the other tests: one needs a software
/// keyboard, the other needs the app to be killed and relaunched.
void main() {
  setUpAll(loadUnifyFonts);

  group('the keyboard does not cover the sign-in form', () {
    /// Pumps the sign-in screen with a software keyboard taking [keyboard]
    /// logical pixels off the bottom, the way Android reports it.
    Future<void> pumpWithKeyboard(
      WidgetTester tester,
      double keyboard, {
      Size size = const Size(360, 640),
    }) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 2);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          // ignore: always_specify_types — Override is not exported.
          overrides: [
            repositoryProvider.overrideWithValue(
              DemoRepository(now: () => kFixedNow),
            ),
          ],
          child: MaterialApp(
            theme: buildUnifyTheme(),
            locale: const Locale('en'),
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            builder: (BuildContext context, Widget? child) => DefaultTextStyle(
              style: UText.body,
              child: child ?? const SizedBox.shrink(),
            ),
            home: const SignInScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1400));
    }

    testWidgets('both fields stay above the keyboard', (
      WidgetTester tester,
    ) async {
      // A 300px keyboard on a 640px phone leaves 340px of usable screen, which
      // is where a fixed-Spacer layout would put the fields underneath it.
      await pumpWithKeyboard(tester, 300);

      expect(tester.takeException(), isNull);

      for (final Element field in find.byType(UTextField).evaluate()) {
        expect(
          tester.getRect(find.byWidget(field.widget)).bottom,
          lessThanOrEqualTo(640 - 300),
          reason: 'a field under the keyboard cannot be typed into',
        );
      }
    });

    testWidgets('the Sign in button can be reached while typing', (
      WidgetTester tester,
    ) async {
      await pumpWithKeyboard(tester, 300);

      // The form scrolls, which is the right answer on a short phone — what
      // must never happen is the old bug, where a fixed layout pushed the
      // button off the screen with no way to scroll to it.
      await tester.ensureVisible(find.byType(UPrimaryButton));
      await tester.pump();

      final Rect button = tester.getRect(find.byType(UPrimaryButton));
      expect(
        button.bottom,
        lessThanOrEqualTo(640 - 300),
        reason: 'Sign in must be reachable while typing',
      );
    });

    testWidgets('and a very tall keyboard still does not overflow', (
      WidgetTester tester,
    ) async {
      // Some keyboards with a suggestion strip take well over half the screen.
      await pumpWithKeyboard(tester, 420);
      expect(tester.takeException(), isNull);
    });

    testWidgets('typing with the keyboard up actually reaches the fields', (
      WidgetTester tester,
    ) async {
      // The gap the first fix left, on the screen this replaced: the field sat
      // above the keyboard and still could not be typed into. "I couldn't
      // write in the boxes" was the report.
      await pumpWithKeyboard(tester, 300);

      await tester.enterText(find.byType(EditableText).first, '210145');
      await tester.enterText(find.byType(EditableText).last, 'hunter2');
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('210145'), findsOneWidget);
      // The password is in the field, and hidden while it is there.
      expect(
        tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
        isTrue,
      );
      expect(
        tester.widget<UPrimaryButton>(find.byType(UPrimaryButton)).onPressed,
        isNotNull,
        reason: 'with both fields filled in, Sign in has to be live',
      );
    });

    testWidgets('a password can be revealed, and hidden again', (
      WidgetTester tester,
    ) async {
      await pumpWithKeyboard(tester, 300);
      await tester.enterText(find.byType(EditableText).last, 'hunter2');
      await tester.pump();

      bool obscured() => tester
          .widget<EditableText>(find.byType(EditableText).last)
          .obscureText;

      expect(
        find.byIcon(UIcons.eye),
        findsOneWidget,
        reason: 'a password field needs a way to check what was typed',
      );
      await tester.tap(find.byIcon(UIcons.eye));
      await tester.pump();
      expect(
        obscured(),
        isFalse,
        reason: 'typing a password blind is how people lock themselves out',
      );

      await tester.tap(find.byIcon(UIcons.eyeOff));
      await tester.pump();
      expect(obscured(), isTrue);
    });

    testWidgets('with no keyboard the layout is unchanged', (
      WidgetTester tester,
    ) async {
      await pumpWithKeyboard(tester, 0);
      expect(tester.takeException(), isNull);
      expect(find.byType(UTextField), findsNWidgets(2));
      expect(find.byType(UPrimaryButton), findsOneWidget);
    });
  });

  group('a session survives the app being closed', () {
    /// Starts the app from cold with whatever the keystore already holds,
    /// exactly as a relaunch does.
    Future<void> launchWith(WidgetTester tester, {required bool signedIn}) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = kPhone * 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          // ignore: always_specify_types — Override is not exported.
          overrides: [
            nowProvider.overrideWithValue(() => kFixedNow),
            repositoryProvider.overrideWithValue(
              DemoRepository(now: () => kFixedNow, signedIn: signedIn),
            ),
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
      // The session loads asynchronously; the router redirects once it has.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets('a signed-in student relaunches straight into the app', (
      WidgetTester tester,
    ) async {
      // The shape of the old bug: the flag was stored, but a cold start begins
      // at Routes.home and the redirect sent them somewhere else anyway.
      await launchWith(tester, signedIn: true);

      expect(find.byType(StudentShell), findsOneWidget);
      expect(find.byType(SignInScreen), findsNothing);
    });

    testWidgets('nobody signed in gets the sign-in screen', (
      WidgetTester tester,
    ) async {
      await launchWith(tester, signedIn: false);

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(StudentShell), findsNothing);
    });
  });
}
