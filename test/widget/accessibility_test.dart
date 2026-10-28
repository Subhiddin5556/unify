import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/lesson_row.dart';
import 'package:unify/design/components/text_field.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/features/profile/profile_screen.dart';
import 'package:unify/features/search/search_screen.dart';
import 'package:unify/features/today/today_screen.dart';
import 'package:unify/features/updates/updates_screen.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

void main() {
  setUpAll(loadUnifyFonts);

  final List<(String name, Widget screen, bool signedIn)> screens =
      <(String, Widget, bool)>[
        ('sign in', const SignInScreen(), false),
        ('today', const TodayScreen(), true),
        ('week', const WeekScreen(), true),
        ('search', const SearchScreen(), true),
        ('updates', const UpdatesScreen(), true),
        ('profile', const ProfileScreen(), true),
      ];

  for (final (String name, Widget screen, bool signedIn) in screens) {
    testWidgets('$name survives 1.3x text', (WidgetTester tester) async {
      await pumpUnifyWithProviders(
        tester,
        screen,
        signedIn: signedIn,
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
        signedIn: signedIn,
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

  // A time that wraps is not an overflow, so nothing above would catch it:
  // "08:00" broke into "08:0" and "0" at 1.3x on a narrow phone, in the one
  // column of a timetable somebody is looking for. Measured here rather than
  // eyeballed, because the next person to pick a number for that column will
  // not know this happened.
  testWidgets('a time never wraps, however large the text', (
    WidgetTester tester,
  ) async {
    for (final double scale in <double>[1.0, 1.3, 2.0]) {
      await pumpUnifyWithProviders(
        tester,
        const WeekScreen(),
        textScale: scale,
        size: const Size(360, 640),
      );
      await tester.pump(const Duration(milliseconds: 600));

      final BuildContext context = tester.element(
        find.byType(ULessonRow).first,
      );
      final TextPainter painter = TextPainter(
        text: TextSpan(text: '08:00', style: ULessonRow.startStyle),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();

      expect(
        painter.width,
        lessThanOrEqualTo(ULessonRow.timeColumnWidth(context)),
        reason: 'a start time has to fit its column at ${scale}x text',
      );
      painter.dispose();
    }
  });

  // The lesson sheet is where a class is read in full, and its one long line
  // is a weekday, a date and a time range together — "Wednesday, 14 October ·
  // 09:30–10:50". That is the string that breaks first, on the narrowest
  // phone, at the largest text, so it is worth its own two tests.
  for (final (String what, double scale, Size size) in <(String, double, Size)>[
    ('1.3x text', 1.3, kPhone),
    ('a 360x640 screen', 1.0, const Size(360, 640)),
  ]) {
    testWidgets('the lesson sheet survives $what', (WidgetTester tester) async {
      // Through search, which opens the sheet itself. A Week pumped on its own
      // has no handler to open one, so tapping a row there proves nothing —
      // which is exactly what this test did until it was looked at.
      await pumpUnifyWithProviders(
        tester,
        const SearchScreen(),
        textScale: scale,
        size: size,
      );
      await tester.enterText(find.byType(UTextField), 'data');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Data Structures').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Teacher'),
        findsOneWidget,
        reason: 'the sheet has to be open for this to test anything',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'the lesson sheet overflowed at $what',
      );
    });
  }
}
