import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/onboarding/notifications_intro_screen.dart';
import 'package:unify/features/onboarding/subgroup_screen.dart';
import 'package:unify/features/onboarding/welcome_screen.dart';
import 'package:unify/features/search/search_screen.dart';
import 'package:unify/features/settings/settings_screen.dart';
import 'package:unify/features/today/today_screen.dart';
import 'package:unify/features/updates/updates_screen.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

/// Readme §4.3: "System text scaling up to 1.3× must never clip or overlap."
///
/// A RenderFlex overflow is reported to the test binding as an exception, so
/// pumping each screen at 1.3× and asserting no exception was recorded is a
/// real check rather than a visual guess.
void main() {
  setUpAll(loadUnifyFonts);

  final List<(String name, Widget screen, bool joined)> screens =
      <(String, Widget, bool)>[
        ('welcome', const WelcomeScreen(), false),
        ('subgroup', const SubgroupScreen(), true),
        ('notifications', const NotificationsIntroScreen(), true),
        ('today', const TodayScreen(), true),
        ('week', const WeekScreen(), true),
        ('search', const SearchScreen(), true),
        ('updates', const UpdatesScreen(), true),
        ('settings', const SettingsScreen(), true),
      ];

  for (final (String name, Widget screen, bool joined) in screens) {
    testWidgets('$name survives 1.3x text', (WidgetTester tester) async {
      await pumpUnifyWithProviders(
        tester,
        screen,
        joined: joined,
        textScale: 1.3,
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        tester.takeException(),
        isNull,
        reason: '$name overflowed at 1.3x text scaling',
      );
    });

    testWidgets('$name survives a small screen', (WidgetTester tester) async {
      // A 360x640 phone is still common, and is where a layout that only ever
      // ran at 390x844 falls over.
      await pumpUnifyWithProviders(
        tester,
        screen,
        joined: joined,
        size: const Size(360, 640),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        tester.takeException(),
        isNull,
        reason: '$name overflowed on a 360x640 screen',
      );
    });
  }
}
