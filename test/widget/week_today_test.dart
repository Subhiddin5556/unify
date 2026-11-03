import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

/// The way back from three weeks out.
///
/// Week opens on today and swipes a day at a time, so a student who has gone
/// looking at December has no idea how far they have come — and the only way
/// back was swiping it all again. The header grows a Today button while the
/// open day is not today, and loses it when it is: a control that does nothing
/// is a control somebody has to work out.
void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  testWidgets('today itself offers no way back to today', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(tester, const WeekScreen());
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Today'), findsNothing);
  });

  testWidgets('a day away from today does, and it goes back', (
    WidgetTester tester,
  ) async {
    // Three weeks out, which is where this is missed.
    await pumpUnifyWithProviders(
      tester,
      WeekScreen(initialDate: DateTime(2026, 10, 26)),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    // Back where it started — and the button has gone with it, because it
    // would now do nothing.
    expect(find.text('Today'), findsNothing);
  });
}
