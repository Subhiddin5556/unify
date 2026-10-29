import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/profile/absences_screen.dart';
import 'package:unify/features/profile/profile_screen.dart';

import '../support/unify_test_app.dart';

/// The way from the one number on Profile to the lessons it is made of.
///
/// "You have missed 30 of 46" is only half an answer, and the half a student
/// doubts. The other half — which Tuesday, which subject, whose class — is
/// already on every lesson the portal sends. It reads newest first, because
/// the one being checked is nearly always the one that just happened, and each
/// row opens the same detail sheet Today and Week open.
void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  testWidgets('the attendance card opens the lessons behind the figure', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Which lessons'), findsOneWidget);

    await tester.tap(find.text('Which lessons'));
    await tester.pumpAndSettle();

    expect(find.byType(AbsencesScreen), findsOneWidget);
    // The day it was missed, leading, then what it was and who took it — one
    // flat list in date order rather than a pile per subject.
    expect(find.textContaining('Wednesday'), findsWidgets);
    expect(
      find.textContaining('MATH 201 Linear Algebra'),
      findsOneWidget,
      reason: 'the subject sits under the day, with the teacher',
    );
    expect(find.textContaining('Dr. Elena Vasquez'), findsOneWidget);
  });

  testWidgets('a row opens the lesson, as every other list does', (
    WidgetTester tester,
  ) async {
    // The screen used to be the one place in the app where a lesson was named
    // and could not be opened. Tapping it now shows the same sheet Today and
    // Week show, so a student checking an absence can see the room, the kind
    // of lesson and whatever note the teacher left on the register.
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Which lessons'));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('MATH 201 Linear Algebra').first);
    await tester.pumpAndSettle();

    expect(
      find.text('Dr. Elena Vasquez'),
      findsWidgets,
      reason: 'the sheet names the teacher on its own row',
    );
  });

  testWidgets('and comes back', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Which lessons'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(AbsencesScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);
  });
}
