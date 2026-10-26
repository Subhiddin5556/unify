import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/profile/absences_screen.dart';
import 'package:unify/features/profile/profile_screen.dart';

import '../support/unify_test_app.dart';

/// The way from the one number on Profile to the lessons it is made of.
///
/// "You have missed 12 of your 36 hours" is only half an answer, and the half
/// a student doubts. The other half — which subject, which Tuesday, whose
/// class — is already on every lesson the portal sends.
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
    // The subject, the day it was missed, and who takes it.
    expect(find.text('MATH 201 Linear Algebra'), findsOneWidget);
    expect(find.textContaining('Wednesday'), findsWidgets);
    expect(find.text('Dr. Elena Vasquez'), findsOneWidget);
    expect(find.text('1 lesson'), findsOneWidget);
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
