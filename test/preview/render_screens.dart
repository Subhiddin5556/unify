import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/features/courses/courses_screen.dart';
import 'package:unify/features/onboarding/notifications_intro_screen.dart';
import 'package:unify/features/settings/settings_screen.dart';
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
  setUpAll(loadUnifyFonts);

  testWidgets('sign in', (WidgetTester tester) async {
    await pumpUnifyWithProviders(
      tester,
      const SignInScreen(),
      signedIn: false,
    );
    await _shot(tester, 'screen_sign_in');
  });

  testWidgets('notifications intro', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const NotificationsIntroScreen());
    await _shot(tester, 'screen_notifications');
  });

  testWidgets('today', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const TodayScreen());
    await _shot(tester, 'screen_today');
  });

  testWidgets('week', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const WeekScreen());
    await _shot(tester, 'screen_week');
  });

  testWidgets('courses', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const CoursesScreen());
    await _shot(tester, 'screen_courses');
  });

  testWidgets('settings', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const SettingsScreen());
    await _shot(tester, 'screen_settings');
  });

  testWidgets('shell', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const StudentShell());
    await _shot(tester, 'screen_shell');
  });
}
