import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/demo/demo_admin_repository.dart';
import 'package:unify/data/demo/demo_data.dart';
import 'package:unify/data/demo/demo_repository.dart';
import 'package:unify/data/demo/demo_store.dart';
import 'package:unify/data/preferences_session_store.dart';
import 'package:unify/data/session.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/features/admin/admin_shell.dart';
import 'package:unify/features/onboarding/welcome_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// Leaving a course has to actually leave it, from every way in.
///
/// Reported from the phone: "a person can't leave a course". The repository and
/// the database were both fine when tested directly — a signed-in device can
/// DELETE its own membership row and the policy allows it — so whatever is
/// wrong is above that, in the screen or the routing.
void main() {
  setUpAll(loadUnifyFonts);

  /// The whole app, routed, joined to the demo course.
  Future<void> pumpApp(WidgetTester tester, {bool isAdmin = false}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = kPhone * 2;
    addTearDown(tester.view.reset);

    final DemoStore store = DemoStore(now: () => kFixedNow);

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          demoStoreProvider.overrideWithValue(store),
          adminRepositoryProvider.overrideWithValue(
            DemoAdminRepository(store, now: () => kFixedNow),
          ),
          repositoryProvider.overrideWithValue(
            DemoRepository(now: () => kFixedNow, store: store),
          ),
          sessionStoreProvider.overrideWithValue(
            InMemorySessionStore(
              Session(
                membership: const Membership(courseId: DemoData.courseId),
                isAdmin: isAdmin,
              ),
            ),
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

  testWidgets('a student can leave their course', (WidgetTester tester) async {
    await pumpApp(tester);
    expect(find.byType(StudentShell), findsOneWidget);

    // Settings is the last tab.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Leave course'));
    await tester.pumpAndSettle();

    expect(find.text('Leave this course?'), findsOneWidget);

    // The confirmation sheet's own Leave button. Nothing Material here: the
    // house style forbids it, so this is UPrimaryButton.
    await tester.tap(find.widgetWithText(UPrimaryButton, 'Leave'));
    await tester.pumpAndSettle();

    expect(
      find.byType(WelcomeScreen),
      findsOneWidget,
      reason: 'leaving must land back on the code screen',
    );
    expect(find.byType(StudentShell), findsNothing);
  });

  testWidgets('an admin who joined a course can leave it too', (
    WidgetTester tester,
  ) async {
    // An admin lands in the panel, so reach the student app the way they do.
    await pumpApp(tester, isAdmin: true);
    expect(find.byType(AdminShell), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit admin mode'));
    await tester.pumpAndSettle();
    expect(find.byType(StudentShell), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave course'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(UPrimaryButton, 'Leave'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('Preview as student does not offer to leave the course', (
    WidgetTester tester,
  ) async {
    // The preview is someone else's course shown inside the admin's own
    // session. "Leave course" there would delete the admin's real membership
    // while appearing to do nothing, because the preview passes no
    // onLeftCourse callback for the screen to route with.
    await pumpApp(tester, isAdmin: true);

    await tester.tap(find.text('Preview as student'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CS-2A'));
    await tester.pumpAndSettle();

    expect(find.byType(StudentShell), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(
      find.text('Leave course'),
      findsNothing,
      reason: 'a preview must not be able to change the real session',
    );
    expect(
      find.text('Subgroup'),
      findsNothing,
      reason: 'nor change the real subgroup',
    );
  });

  testWidgets('Preview as student has a visible way back', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, isAdmin: true);
    await tester.tap(find.text('Preview as student'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CS-2A'));
    await tester.pumpAndSettle();

    expect(find.byType(StudentShell), findsOneWidget);
    expect(
      find.text('Done'),
      findsOneWidget,
      reason: 'the only way out used to be the system back gesture',
    );

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byType(StudentShell), findsNothing);
    expect(
      find.text('Choose a course'),
      findsOneWidget,
      reason: 'Done returns to the preview picker, inside the admin panel',
    );
  });
}
