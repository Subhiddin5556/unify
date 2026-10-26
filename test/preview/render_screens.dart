import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/features/profile/profile_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/features/today/today_screen.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pump();
  for (int i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('out/$name.png'),
  );
}

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    // These are rendered, never asserted on. `test/preview/out/` is gitignored
    // — look at the pictures, do not fail a build over them — so on a fresh
    // clone there is nothing to compare against and five tests failed before
    // anybody had changed a line. Writing them every run is what the folder is
    // for, and it means `flutter test` passes the moment the repository is
    // cloned.
    autoUpdateGoldenFiles = true;
  });

  testWidgets('sign in', (WidgetTester tester) async {
    await pumpUnifyWithProviders(
      tester,
      const SignInScreen(),
      signedIn: false,
    );
    await _shot(tester, 'screen_sign_in');
  });

  testWidgets('today', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const TodayScreen());
    await _shot(tester, 'screen_today');
  });

  testWidgets('week', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const WeekScreen());
    await _shot(tester, 'screen_week');
  });

  testWidgets('profile', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await _shot(tester, 'screen_profile');
  });

  testWidgets('shell', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const StudentShell());
    await _shot(tester, 'screen_shell');
  });
}
