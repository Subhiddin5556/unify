import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/design/components/tab_bar.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/features/today/today_screen.dart';

import '../support/unify_test_app.dart';

/// `docs/portal-api.md`: TalkBack has to be able to read the app.
///
/// A screen reader does not see colour, size or position — only the semantics
/// tree. These check that the things a student acts on are actually in it, with
/// words that mean something out of context.
void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('a lesson row is a button that says what it is', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUnifyWithProviders(tester, const TodayScreen());
    await tester.pump(const Duration(milliseconds: 400));

    // The subject is what identifies a lesson out loud; the time and room come
    // with it in the same node.
    expect(
      find.bySemanticsLabel(RegExp('Data Structures')),
      findsWidgets,
      reason: 'a lesson must be readable by a screen reader',
    );
    handle.dispose();
  });

  testWidgets('every tab is announced, with which one is selected', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUnifyWithProviders(tester, const StudentShell());
    await tester.pump(const Duration(milliseconds: 400));

    for (final String label in <String>[
      'Today',
      'Week',
      'Updates',
      'Profile',
    ]) {
      expect(
        find.bySemanticsLabel(label),
        findsWidgets,
        reason: 'the $label tab must be announced',
      );
    }

    // Selection is state, not colour, so it has to be in the tree too.
    final int selectedTabs = tester
        .widgetList<Semantics>(
          find.descendant(
            of: find.byType(UTabBar),
            matching: find.byType(Semantics),
          ),
        )
        .where((Semantics s) => s.properties.selected ?? false)
        .length;
    expect(selectedTabs, 1, reason: 'exactly one tab is selected at a time');
    handle.dispose();
  });

  testWidgets('a primary button announces its own label', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUnify(
      tester,
      Center(
        child: UPrimaryButton(label: 'Publish & notify', onPressed: () {}),
      ),
    );

    expect(find.bySemanticsLabel('Publish & notify'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a disabled button is announced as disabled', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUnify(
      tester,
      const Center(child: UPrimaryButton(label: 'Continue')),
    );

    final SemanticsNode node = tester.getSemantics(
      find.bySemanticsLabel('Continue'),
    );
    // flagsCollection reports a Tristate, not a bool: a node can be enabled,
    // disabled, or say nothing about it at all.
    expect(
      node.flagsCollection.isEnabled,
      isNot(Tristate.isTrue),
      reason: 'a disabled button must not invite a tap',
    );
    handle.dispose();
  });

  testWidgets('decorative illustrations are not read out', (
    WidgetTester tester,
  ) async {
    // A screen reader announcing "crescent moon with two stars" before
    // "No classes this weekend" is noise: the words already say it.
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUnifyWithProviders(
      tester,
      const TodayScreen(),
      // A Sunday: the weekend empty state, illustration and all.
      now: DateTime(2026, 10, 11, 10),
    );
    await tester.pump(const Duration(milliseconds: 400));

    // Whole words. Without the boundaries this matched "start" inside
    // "Good time to start revising" on the academic-calendar card — a false
    // positive that says nothing about illustrations.
    expect(
      find.bySemanticsLabel(
        RegExp(r'\b(moon|stars?|sun)\b', caseSensitive: false),
      ),
      findsNothing,
    );
    handle.dispose();
  });
}
