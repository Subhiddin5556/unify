import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/demo/demo_data.dart';
import 'package:unify/data/preferences_session_store.dart';
import 'package:unify/data/session.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/design/components/code_input.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/features/admin/admin_shell.dart';
import 'package:unify/features/onboarding/welcome_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// Bugs found by running the app on a real phone, kept fixed.
///
/// Neither of these could be caught by the existing tests: one needs a software
/// keyboard, the other needs the app to be killed and relaunched.
void main() {
  setUpAll(loadUnifyFonts);

  group('the keyboard does not cover the code entry', () {
    /// Pumps the welcome screen with a software keyboard taking [keyboard]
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
            sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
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
            home: const WelcomeScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1400));
    }

    testWidgets('the code boxes stay above the keyboard', (
      WidgetTester tester,
    ) async {
      // A 300px keyboard on a 640px phone leaves 340px of usable screen, which
      // is where the old fixed-Spacer layout put the field underneath it.
      await pumpWithKeyboard(tester, 300);

      expect(tester.takeException(), isNull);

      final Rect field = tester.getRect(find.byType(UCodeInput));
      expect(
        field.bottom,
        lessThanOrEqualTo(640 - 300),
        reason: 'the code boxes must not sit under the keyboard',
      );
    });

    testWidgets('the Continue button stays above the keyboard', (
      WidgetTester tester,
    ) async {
      await pumpWithKeyboard(tester, 300);

      final Rect button = tester.getRect(find.byType(UPrimaryButton));
      expect(
        button.bottom,
        lessThanOrEqualTo(640 - 300),
        reason: 'Continue must be reachable while typing',
      );
    });

    testWidgets('and a very tall keyboard still does not overflow', (
      WidgetTester tester,
    ) async {
      // Some keyboards with a suggestion strip take well over half the screen.
      await pumpWithKeyboard(tester, 420);
      expect(tester.takeException(), isNull);
    });

    testWidgets('and typing with the keyboard up actually reaches the boxes', (
      WidgetTester tester,
    ) async {
      // The gap the first fix left: `code_input_test.dart` proves typing works
      // on the component in isolation, and the tests above prove the field sits
      // above the keyboard — but nothing proved you can *type* once the screen
      // has been rearranged around an open keyboard. That is precisely what was
      // reported from the phone: "I couldn't write in the boxes".
      await pumpWithKeyboard(tester, 300);

      await tester.tap(find.byType(UCodeInput));
      await tester.pump();

      tester.testTextInput.enterText('demo26');
      await tester.pump();

      final List<String> shown = tester
          .widgetList<Text>(find.byType(Text))
          .map((Text t) => t.data ?? '')
          .where((String s) => s.length == 1)
          .toList(growable: false);

      expect(
        shown,
        <String>['D', 'E', 'M', 'O', '2', '6'],
        reason: 'each character must appear in its box while the keyboard is up',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('an admin-length code can be typed too', (
      WidgetTester tester,
    ) async {
      // Past six characters the boxes merge into one field. If the merge broke
      // under the scrolling layout, a long code would be untypeable — and the
      // admin code is the only thing that is ever this long.
      await pumpWithKeyboard(tester, 300);

      await tester.tap(find.byType(UCodeInput));
      await tester.pump();

      tester.testTextInput.enterText('ABCDEFGHJKMN');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // `find.text` would match twice here: the visible Text and the invisible
      // EditableText behind it both hold the string. Only the drawn one counts.
      expect(
        tester
            .widgetList<Text>(find.byType(Text))
            .map((Text t) => t.data ?? '')
            .toList(growable: false),
        contains('ABCDEFGHJKMN'),
        reason: 'the merged field shows the whole code as one string',
      );

      final Rect field = tester.getRect(find.byType(UCodeInput));
      expect(field.bottom, lessThanOrEqualTo(640 - 300));
    });

    testWidgets('with no keyboard the layout is unchanged', (
      WidgetTester tester,
    ) async {
      await pumpWithKeyboard(tester, 0);
      expect(tester.takeException(), isNull);
      expect(find.byType(UCodeInput), findsOneWidget);
      expect(find.byType(UPrimaryButton), findsOneWidget);
    });
  });

  group('admin mode survives the app being closed', () {
    /// Starts the app from cold with whatever is already in storage, exactly as
    /// a relaunch does.
    Future<void> launchWith(WidgetTester tester, Session stored) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = kPhone * 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          // ignore: always_specify_types — Override is not exported.
          overrides: [
            nowProvider.overrideWithValue(() => kFixedNow),
            sessionStoreProvider.overrideWithValue(
              InMemorySessionStore(stored),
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

    testWidgets('an admin relaunches into the admin panel', (
      WidgetTester tester,
    ) async {
      // The bug: the flag was stored, but a cold start begins at Routes.home,
      // so the app opened on the student screens and looked signed out.
      await launchWith(tester, const Session(isAdmin: true));

      expect(find.byType(AdminShell), findsOneWidget);
      expect(find.byType(StudentShell), findsNothing);
    });

    testWidgets('an admin who also joined a course still lands in the panel', (
      WidgetTester tester,
    ) async {
      await launchWith(
        tester,
        const Session(
          membership: Membership(courseId: DemoData.courseId),
          isAdmin: true,
        ),
      );

      expect(find.byType(AdminShell), findsOneWidget);
    });

    testWidgets('a plain student still relaunches into the student app', (
      WidgetTester tester,
    ) async {
      await launchWith(
        tester,
        const Session(membership: Membership(courseId: DemoData.courseId)),
      );

      expect(find.byType(StudentShell), findsOneWidget);
      expect(find.byType(AdminShell), findsNothing);
    });

    testWidgets('someone who has joined nothing gets the code screen', (
      WidgetTester tester,
    ) async {
      await launchWith(tester, Session.empty);

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(AdminShell), findsNothing);
    });
  });
}
