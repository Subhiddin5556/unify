import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/design/components/text_field.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

/// Every way signing in can end.
///
/// **The bug these exist for was a freeze, and nothing here was testing it.**
/// Both fields were disabled for the length of the request, while one of them
/// held focus: disabling a focused `CupertinoTextField` tears down its text
/// input connection, and re-enabling it does not bring the keyboard back,
/// because the focus node never lost focus and so nothing fires to reopen one.
/// The error appeared and the button came back — and the boxes could not be
/// typed into again, which from the outside is an app that has to be killed
/// from recent apps.
///
/// The only test that mentioned wrong details checked that the button stays
/// disabled with one field filled. It never signed in, never got a rejection
/// back and never looked at the screen afterwards, so it passed throughout.
/// Hence the rule here: **every outcome is driven to the end, and the screen
/// is left usable.**
void main() {
  setUpAll(loadUnifyFonts);

  late FakeRepository repository;

  Future<void> pumpSignIn(WidgetTester tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = kPhone * 2;
    addTearDown(tester.view.reset);

    repository = sampleRepository(kFixedNow, signedIn: false);

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          repositoryProvider.overrideWithValue(repository),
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

  Future<void> type(
    WidgetTester tester, {
    String? username,
    String? password,
  }) async {
    if (username != null) {
      await tester.enterText(find.byType(EditableText).first, username);
    }
    if (password != null) {
      await tester.enterText(find.byType(EditableText).last, password);
    }
    await tester.pump();
  }

  Future<void> tapSignIn(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(UPrimaryButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  /// The error the given field is carrying, or null.
  String? errorUnder(WidgetTester tester, String label) {
    final Finder field = find.byWidgetPredicate(
      (Widget w) => w is UTextField && w.label == label,
    );
    return tester.widget<UTextField>(field).errorText;
  }

  bool buttonBusy(WidgetTester tester) =>
      tester.widget<UPrimaryButton>(find.byType(UPrimaryButton)).busy;

  group('the freeze', () {
    testWidgets('the fields are never disabled, not even mid-request', (
      WidgetTester tester,
    ) async {
      // The root cause, pinned at its narrowest. `enabled: !_busy` on these
      // two is what stranded the keyboard, so what is asserted is that the
      // request does not touch `enabled` at all.
      await pumpSignIn(tester);
      repository.signInDelay = const Duration(seconds: 2);

      await type(tester, username: '210145', password: 'hunter2');
      await tester.tap(find.widgetWithText(UPrimaryButton, 'Sign in'));
      await tester.pump();

      expect(buttonBusy(tester), isTrue, reason: 'the button is the busy one');
      for (final Element field in find.byType(UTextField).evaluate()) {
        expect(
          (field.widget as UTextField).enabled,
          isTrue,
          reason:
              'a field disabled while it has focus cannot get its keyboard '
              'back, which is the freeze',
        );
      }
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('and after a refusal the screen still takes typing', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      await type(tester, username: '210145', password: 'wrong');
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Password'), 'Incorrect password');

      // The part that was impossible on a phone: carry on typing.
      await type(tester, password: 'hunter2');
      expect(find.text('hunter2'), findsOneWidget);
      expect(
        errorUnder(tester, 'Password'),
        isNull,
        reason: 'the error goes as soon as they start fixing it',
      );

      await tapSignIn(tester);
      expect(find.byType(StudentShell), findsOneWidget);
    });

    testWidgets('a request that never answers still gives the button back', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      repository.signInHangs = true;

      await type(tester, username: '210145', password: 'hunter2');
      await tester.tap(find.widgetWithText(UPrimaryButton, 'Sign in'));
      await tester.pump();
      expect(buttonBusy(tester), isTrue);

      // Past the watchdog. Nothing below answered, and the screen is still
      // the student's: this is the case that used to spin until the app was
      // killed from recent apps.
      await tester.pump(const Duration(seconds: 40));
      await tester.pumpAndSettle();

      expect(buttonBusy(tester), isFalse);
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(
        find.text('No connection. Check your internet and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('and it cannot be submitted twice', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      repository.signInDelay = const Duration(seconds: 2);

      await type(tester, username: '210145', password: 'hunter2');
      await tester.tap(find.widgetWithText(UPrimaryButton, 'Sign in'));
      await tester.pump();
      // Found by type, not by label: while busy the button shows a spinner
      // instead of the word, which is itself the thing being checked. The tap
      // lands on nothing, which is the point.
      expect(find.widgetWithText(UPrimaryButton, 'Sign in'), findsNothing);
      await tester.tap(find.byType(UPrimaryButton), warnIfMissed: false);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(repository.signIns, 1);
    });
  });

  group('what the portal refused', () {
    testWidgets('an unknown username says so, under the username', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      repository.signInResult = const SignInUnknownUser();

      await type(tester, username: '999999', password: 'hunter2');
      await tapSignIn(tester);

      expect(
        errorUnder(tester, 'Username'),
        'No account found with this username',
      );
      expect(
        errorUnder(tester, 'Password'),
        isNull,
        reason: 'the password was never the problem',
      );
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(
        find.text('999999'),
        findsOneWidget,
        reason: 'what they typed is kept',
      );
    });

    testWidgets('a wrong password says so, under the password', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      await type(tester, username: '210145', password: 'wrong');
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Password'), 'Incorrect password');
      expect(errorUnder(tester, 'Username'), isNull);
      expect(find.text('210145'), findsOneWidget);
    });

    testWidgets('and correcting one leaves the other one alone', (
      WidgetTester tester,
    ) async {
      // Typing in the username must not wipe "Incorrect password" off the
      // screen: it is the one thing they still need to know.
      await pumpSignIn(tester);
      await type(tester, username: '210145', password: 'wrong');
      await tapSignIn(tester);

      await type(tester, username: '210146');
      expect(errorUnder(tester, 'Password'), 'Incorrect password');
    });
  });

  group('before anything is sent', () {
    testWidgets('an empty username is asked for, not posted', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      await type(tester, password: 'hunter2');
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Username'), 'Enter your username');
      expect(repository.signIns, 0, reason: 'nothing was asked of the portal');
      expect(buttonBusy(tester), isFalse);
    });

    testWidgets('an empty password is asked for', (WidgetTester tester) async {
      await pumpSignIn(tester);
      await type(tester, username: '210145');
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Password'), 'Enter your password');
      expect(errorUnder(tester, 'Username'), isNull);
      expect(repository.signIns, 0);
    });

    testWidgets('and both at once, each under its own field', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Username'), 'Enter your username');
      expect(errorUnder(tester, 'Password'), 'Enter your password');
      expect(repository.signIns, 0);
    });

    testWidgets('a username of nothing but spaces is empty', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      await type(tester, username: '   ', password: 'hunter2');
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Username'), 'Enter your username');
      expect(repository.signIns, 0);
    });
  });

  group('when nothing answers', () {
    testWidgets('no connection is said once, above the button', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      repository.signInResult = const SignInUnavailable(offline: true);

      await type(tester, username: '210145', password: 'hunter2');
      await tapSignIn(tester);

      // Not under either field: neither of them is wrong.
      expect(errorUnder(tester, 'Username'), isNull);
      expect(errorUnder(tester, 'Password'), isNull);
      expect(
        find.text('No connection. Check your internet and try again.'),
        findsOneWidget,
      );
      expect(buttonBusy(tester), isFalse);
    });

    testWidgets('a silent portal does not read as a wrong password', (
      WidgetTester tester,
    ) async {
      // The phone is online and the portal did not answer. Saying "check
      // your internet" sends somebody to their wifi settings; saying nothing
      // about their details sends them hunting for a typo. It says which it
      // is, and says their details are fine.
      await pumpSignIn(tester);
      repository.signInResult = const SignInUnavailable(offline: false);

      await type(tester, username: '210145', password: 'hunter2');
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Username'), isNull);
      expect(errorUnder(tester, 'Password'), isNull);
      expect(find.textContaining("portal isn't answering"), findsOneWidget);
      expect(
        find.text('No connection. Check your internet and try again.'),
        findsNothing,
      );
    });

    testWidgets('the portal refusing Unify is not blamed on the student', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      repository.signInResult = const SignInBlocked();

      await type(tester, username: '210145', password: 'hunter2');
      await tapSignIn(tester);

      expect(errorUnder(tester, 'Password'), isNull);
      expect(find.textContaining('turned Unify away, not you'), findsOneWidget);
    });

    testWidgets('and typing again clears the message', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      repository.signInResult = const SignInUnavailable(offline: true);

      await type(tester, username: '210145', password: 'hunter2');
      await tapSignIn(tester);
      await type(tester, password: 'hunter22');

      expect(
        find.text('No connection. Check your internet and try again.'),
        findsNothing,
      );
    });
  });

  group('and when it works', () {
    testWidgets('the timetable is what comes next', (
      WidgetTester tester,
    ) async {
      await pumpSignIn(tester);
      await type(tester, username: '210145', password: 'hunter2');
      await tapSignIn(tester);

      expect(find.byType(StudentShell), findsOneWidget);
      expect(find.byType(SignInScreen), findsNothing);
      expect(repository.lastUsername, '210145');
      expect(repository.lastStaySignedIn, isTrue);
    });

    testWidgets('a username typed with a stray space still signs in', (
      WidgetTester tester,
    ) async {
      // Pasted or autocorrected with a space on the end is a real way to be
      // told your password is wrong.
      await pumpSignIn(tester);
      await type(tester, username: ' 210145 ', password: 'hunter2');
      await tapSignIn(tester);

      expect(find.byType(StudentShell), findsOneWidget);
      expect(repository.lastUsername, '210145');
    });
  });
}
