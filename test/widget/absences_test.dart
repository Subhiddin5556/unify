import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/profile/absences_screen.dart';
import 'package:unify/features/profile/profile_screen.dart';

import '../support/unify_test_app.dart';

/// The way from the one number on Profile to the lessons it is made of.
///
/// "You have missed 12 lessons" is only half an answer, and the half a student
/// doubts. The other half — which Tuesday, which subject, whose class — is
/// already on every lesson the portal sends, and reads as a term does: oldest
/// first, the most recent miss at the bottom.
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
