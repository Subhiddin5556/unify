import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// Signing in and out has to work from the way in, all the way round.
///
/// The old join-a-course path had a bug nobody caught until a phone found it —
/// "a person can't leave a course" — because the repository was fine and the
/// routing was not. The same shape of mistake is available here, so the whole
/// app is routed for real in these tests rather than a screen pumped on its
/// own.
void main() {
  setUpAll(loadUnifyFonts);

  /// The whole app, routed.
  Future<void> pumpApp(WidgetTester tester, {bool signedIn = true}) async {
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

  testWidgets('nobody signed in lands on the sign-in screen', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: false);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(StudentShell), findsNothing);
  });

  testWidgets('signing in reaches the timetable', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: false);

    await tester.enterText(find.byType(EditableText).first, '210145');
    await tester.enterText(find.byType(EditableText).last, 'hunter2');
    await tester.pump();

    await tester.tap(find.widgetWithText(UPrimaryButton, 'Sign in'));
    await tester.pump();
    await tester.pumpAndSettle();

    // Straight to the timetable. There used to be a notifications explainer
    // in between, with a "Not now" to get past; Android's own prompt now
    // happens inside signing in and nothing stands between the two screens.
    expect(find.byType(StudentShell), findsOneWidget);
  });

  testWidgets('a student can sign out, and lands back at sign-in', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(StudentShell), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Sign out'), 400);
    // And all the way into view: Profile grew a row, and a target that is in
    // the tree but under the tab bar takes a tap that lands nowhere.
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    // Short, because the sheet already has a Sign out button under it: the
    // question only has to name what the button does. The long form — "Are
    // you sure you want to sign out?" over "You'll need your student ID and
    // password to sign back in." — was two sentences to say one thing.
    expect(find.text('Sign out?'), findsOneWidget);
    expect(find.text('You will have to sign in again.'), findsOneWidget);
    // And a way to say no, which is the point of asking.
    expect(find.widgetWithText(UTextButton, 'Cancel'), findsOneWidget);

    // The confirmation sheet's own button. Nothing Material here: the house
    // style forbids it, so this is UPrimaryButton.
    await tester.tap(find.widgetWithText(UPrimaryButton, 'Sign out'));
    await tester.pumpAndSettle();

    expect(
      find.byType(SignInScreen),
      findsOneWidget,
      reason: 'signing out must land back on the way in',
    );
    expect(find.byType(StudentShell), findsNothing);
  });

  testWidgets('a missing field is named rather than silently refused', (
    WidgetTester tester,
  ) async {
    // Sign in used to grey itself out until both fields had something in
    // them, which can only refuse a tap and never explain it. Every outcome
    // of signing in now lives in `test/widget/sign_in_test.dart`; this is
    // here because it is the way in, and the way in is routed for real.
    await pumpApp(tester, signedIn: false);

    await tester.enterText(find.byType(EditableText).first, '210145');
    await tester.pump();

    expect(
      tester.widget<UPrimaryButton>(find.byType(UPrimaryButton)).onPressed,
      isNotNull,
      reason: 'a button that cannot be tapped cannot say what is missing',
    );

    await tester.tap(find.widgetWithText(UPrimaryButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your password'), findsOneWidget);
    expect(find.byType(SignInScreen), findsOneWidget);
  });
}
