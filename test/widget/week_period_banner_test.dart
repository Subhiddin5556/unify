import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

/// Swiping Week ahead has to say what you are swiping past.
///
/// Reported from the phone: "I found only one Constitution Day — where is the
/// midterm week?". The dates were in the database all along, and the demo
/// calendar puts a midterm a fortnight out for the same reason. But a midterm
/// week carries the same lessons as a teaching week, and the only thing naming
/// it was the screen's uppercase eyebrow, eleven pixels above the title. A
/// holiday was findable because its day is dimmed and empty; a midterm was not.
void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  /// The demo calendar anchors Midterm R/2 two weeks after this week's Monday,
  /// so from the fixed Monday clock it runs 19–25 October.
  final DateTime insideMidterm = DateTime(2026, 10, 19);
  final DateTime teachingDay = DateTime(2026, 10, 6);

  testWidgets('a midterm week names itself on the day it covers', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(
      tester,
      WeekScreen(initialDate: insideMidterm),
    );

    expect(
      find.text('Midterm R/2'),
      findsWidgets,
      reason: 'the period has to be named on the page, not only in the eyebrow',
    );
    expect(find.text('MIDTERM'), findsOneWidget);
    expect(
      find.text('19 October – 25 October'),
      findsOneWidget,
      reason: 'how long it runs is the next thing you want to know',
    );
  });

  testWidgets('an ordinary teaching day says nothing', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(tester, WeekScreen(initialDate: teachingDay));

    expect(find.text('MIDTERM'), findsNothing);
    expect(
      find.text('Teaching'),
      findsNothing,
      reason: 'a banner that is always there is furniture and stops being read',
    );
  });
}
