// A developer tool, not a test. See test/preview/render_previews.dart.
//
//     flutter test --update-goldens test/preview/render_screens.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/accent.dart';
import 'package:unify/features/admin/admin_courses_screen.dart';
import 'package:unify/features/admin/admin_import_screen.dart';
import 'package:unify/features/admin/admin_more_screen.dart';
import 'package:unify/features/admin/admin_shell.dart';
import 'package:unify/features/admin/admin_timetable_screen.dart';
import 'package:unify/features/onboarding/notifications_intro_screen.dart';
import 'package:unify/features/onboarding/subgroup_screen.dart';
import 'package:unify/features/onboarding/welcome_screen.dart';
import 'package:unify/features/settings/settings_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/features/today/today_screen.dart';
import 'package:unify/features/updates/updates_screen.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

/// Admin screens live inside AdminShell's accent scope in the app, so a preview
/// that skipped it would show amber buttons in a blue panel.
Widget _admin(Widget child) =>
    UAccentScope(accent: UAccent.admin, child: child);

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

  testWidgets('welcome', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const WelcomeScreen(), joined: false);
    await _shot(tester, 'screen_welcome');
  });

  testWidgets('subgroup', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const SubgroupScreen());
    await _shot(tester, 'screen_subgroup');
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

  testWidgets('updates', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const UpdatesScreen());
    await _shot(tester, 'screen_updates');
  });

  testWidgets('settings', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const SettingsScreen());
    await _shot(tester, 'screen_settings');
  });

  testWidgets('shell', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const StudentShell());
    await _shot(tester, 'screen_shell');
  });

  testWidgets('admin dashboard', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const AdminShell());
    await _shot(tester, 'admin_dashboard');
  });

  testWidgets('admin courses', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, _admin(const AdminCoursesScreen()));
    await _shot(tester, 'admin_courses');
  });

  testWidgets('admin timetable', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, _admin(const AdminTimetableScreen()));
    await _shot(tester, 'admin_timetable');
  });

  testWidgets('admin import', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, _admin(const AdminImportScreen()));
    await _shot(tester, 'admin_import');
  });

  testWidgets('admin more', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, _admin(const AdminMoreScreen()));
    await _shot(tester, 'admin_more');
  });
}
