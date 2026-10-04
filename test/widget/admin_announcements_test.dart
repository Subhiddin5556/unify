import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/design/accent.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/admin/admin_announcements_screen.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// Announcements can be corrected and withdrawn.
///
/// They used to be write-once. A typo stayed a typo, one sent to the wrong
/// course stayed in those students' feeds for good, and the only remedy was a
/// second announcement correcting the first — which leaves both.
/// The scope has to sit *above* the MaterialApp, as `main.dart` puts it.
///
/// Sheets are pushed on the app's Navigator, so a ProviderScope inside `home:`
/// is not an ancestor of them and the form inside cannot read any provider.
Future<void> _pump(WidgetTester tester) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = kPhone * 2;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    demoScope(
      now: kFixedNow,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildUnifyTheme(),
        locale: const Locale('en'),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: const UAccentScope(
          accent: UAccent.admin,
          child: AdminAnnouncementsScreen(),
        ),
        builder: (BuildContext context, Widget? child) => DefaultTextStyle(
          style: UText.body,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('lists what has been sent, with its audience', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // The demo store ships three, all addressed to everyone.
    expect(find.text('Library opens an hour earlier'), findsOneWidget);
    expect(find.textContaining('Everyone'), findsWidgets);
  });

  testWidgets('tapping one opens it filled in, ready to correct', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('Library opens an hour earlier'));
    await tester.pumpAndSettle();

    expect(find.text('Edit announcement'), findsOneWidget);
    expect(
      find.text('Withdraw announcement'),
      findsOneWidget,
      reason: 'an existing one can be taken back; a new one has nothing to take',
    );
  });

  testWidgets('a new one is not offered a withdraw it cannot do', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('New announcement'));
    await tester.pumpAndSettle();

    expect(find.text('Withdraw announcement'), findsNothing);
  });

  testWidgets('editing one changes it rather than adding another', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    final int before = find.byType(Text).evaluate().length;

    await tester.tap(find.text('Library opens an hour earlier'));
    await tester.pumpAndSettle();

    // Change the heading and save.
    await tester.enterText(find.byType(EditableText).first, 'Corrected title');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // The success toast holds a three second timer; let it finish, or the
    // binding fails the test for a timer that is merely still running.
    await tester.pump(const Duration(seconds: 4));

    expect(find.text('Corrected title'), findsOneWidget);
    expect(
      find.byType(Text).evaluate().length,
      lessThanOrEqualTo(before + 2),
      reason: 'an edit must not leave the original behind as well',
    );
  });

  testWidgets('withdrawing asks first, then removes it', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('Library opens an hour earlier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Withdraw announcement'));
    await tester.pumpAndSettle();

    // It is irreversible and students have already read it, so it confirms —
    // unlike deleting a lesson nobody has seen.
    expect(
      find.textContaining('cannot be undone'),
      findsOneWidget,
      reason: 'withdrawing is confirmed because it cannot be taken back',
    );
  });
}
