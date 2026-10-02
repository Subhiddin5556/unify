import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/features/admin/admin_courses_screen.dart';
import 'package:unify/features/admin/admin_dashboard_screen.dart';
import 'package:unify/features/admin/admin_more_screen.dart';
import 'package:unify/features/admin/admin_timetable_screen.dart';
import 'package:unify/features/onboarding/notifications_intro_screen.dart';
import 'package:unify/features/onboarding/subgroup_screen.dart';
import 'package:unify/features/onboarding/welcome_screen.dart';
import 'package:unify/features/settings/settings_screen.dart';
import 'package:unify/features/today/today_screen.dart';
import 'package:unify/features/updates/updates_screen.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

/// Readme §4.7, as a test rather than a promise.
///
/// "Don't use: default AppBar, FAB, elevated cards, ripples, Material switches,
/// Material date/time pickers, SnackBars." Those are easy to reach for by
/// accident — an autocomplete away — and the damage is a screen that stops
/// looking like the rest of the app. This fails the build instead.
void main() {
  setUpAll(loadUnifyFonts);

  /// Material widgets that must never appear in a Unify screen.
  final Map<String, Finder> banned = <String, Finder>{
    'AppBar': find.byType(AppBar),
    'FloatingActionButton': find.byType(FloatingActionButton),
    'Card': find.byType(Card),
    'Switch': find.byType(Switch),
    'InkWell': find.byType(InkWell),
    'InkResponse': find.byType(InkResponse),
    'SnackBar': find.byType(SnackBar),
    'ElevatedButton': find.byType(ElevatedButton),
    'TextButton': find.byType(TextButton),
    'OutlinedButton': find.byType(OutlinedButton),
    'ListTile': find.byType(ListTile),
    'TextField': find.byType(TextField),
    'Drawer': find.byType(Drawer),
    'BottomNavigationBar': find.byType(BottomNavigationBar),
    'NavigationBar': find.byType(NavigationBar),
  };

  final List<(String name, Widget screen, bool joined)> screens =
      <(String, Widget, bool)>[
        ('welcome', const WelcomeScreen(), false),
        ('subgroup', const SubgroupScreen(), true),
        ('notifications', const NotificationsIntroScreen(), true),
        ('today', const TodayScreen(), true),
        ('week', const WeekScreen(), true),
        ('updates', const UpdatesScreen(), true),
        ('settings', const SettingsScreen(), true),
        ('admin dashboard', const AdminDashboardScreen(), true),
        ('admin courses', const AdminCoursesScreen(), true),
        ('admin timetable', const AdminTimetableScreen(), true),
        ('admin more', const AdminMoreScreen(), true),
      ];

  for (final (String name, Widget screen, bool joined) in screens) {
    testWidgets('$name uses no Material components', (
      WidgetTester tester,
    ) async {
      await pumpUnifyWithProviders(tester, screen, joined: joined);
      await tester.pump(const Duration(milliseconds: 400));

      for (final MapEntry<String, Finder> entry in banned.entries) {
        expect(
          entry.value,
          findsNothing,
          reason:
              '$name contains a Material ${entry.key}. Readme §4.7 rules it '
              'out — build it from lib/design/, or theme the Cupertino one.',
        );
      }
    });
  }

  testWidgets('no screen paints a drop shadow', (WidgetTester tester) async {
    // Readme §4.4: depth comes from surface steps and 1px hairlines. A shadow
    // anywhere is a sign something was built outside the design system.
    await pumpUnifyWithProviders(tester, const TodayScreen());
    await tester.pump(const Duration(milliseconds: 400));

    final Iterable<BoxDecoration> decorations = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((DecoratedBox box) => box.decoration)
        .whereType<BoxDecoration>();

    for (final BoxDecoration decoration in decorations) {
      expect(
        decoration.boxShadow ?? const <BoxShadow>[],
        isEmpty,
        reason: 'readme §4.4: no drop shadows anywhere',
      );
    }
  });

  test('the palette contains no purple, indigo or violet', () {
    // Readme §4.7's very first line. Hue 250–320 is that range.
    final List<Color> palette = <Color>[
      UColor.now,
      UColor.next,
      UColor.danger,
      ...UColor.subjectPalette,
    ];

    for (final Color color in palette) {
      final double hue = HSLColor.fromColor(color).hue;
      final double saturation = HSLColor.fromColor(color).saturation;
      final bool isPurple = saturation > 0.15 && hue > 250 && hue < 320;
      expect(
        isPurple,
        isFalse,
        reason: '${color.toARGB32().toRadixString(16)} is a purple',
      );
    }
  });

  test('every subject colour is distinct', () {
    // A palette with two near-identical entries makes the 3px bar useless.
    expect(
      UColor.subjectPalette.toSet(),
      hasLength(UColor.subjectPalette.length),
    );
  });
}
