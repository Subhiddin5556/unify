import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/design/components/tab_bar.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// Tapping the tab you are already on returns that screen to the top.
///
/// Reported from the phone: it was not working on Today. Every screen builds
/// the same scaffold, so if one tab behaves differently the cause is in the
/// shell, not the screen — which is what this pins down, tab by tab.
Future<void> _pumpShell(WidgetTester tester) async {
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
        home: const StudentShell(),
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

/// The scroll view currently on screen for the selected tab.
ScrollableState _visibleScrollable(WidgetTester tester) {
  final Iterable<ScrollableState> states = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((ScrollableState s) => s.position.axis == Axis.vertical);
  return states.firstWhere(
    (ScrollableState s) => s.position.hasContentDimensions,
  );
}

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  for (final String tab in <String>['Today', 'Updates', 'Settings']) {
    testWidgets('$tab returns to the top when its tab is tapped again', (
      WidgetTester tester,
    ) async {
      await _pumpShell(tester);

      Finder tabButton(String label) => find.descendant(
        of: find.byType(UTabBar),
        matching: find.text(label),
      );

      if (tab != 'Today') {
        await tester.tap(tabButton(tab));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      final ScrollableState scrollable = _visibleScrollable(tester);
      if (scrollable.position.maxScrollExtent <= 0) {
        // Nothing to scroll on this screen at this size; the gesture has
        // nothing to prove here.
        return;
      }

      scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
      await tester.pump();
      expect(scrollable.position.pixels, greaterThan(0));

      await tester.tap(tabButton(tab));
      await tester.pumpAndSettle();

      expect(
        scrollable.position.pixels,
        0,
        reason: 'tapping the current tab must scroll $tab back to the top',
      );
    });
  }
}
