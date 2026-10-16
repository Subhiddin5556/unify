import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

/// Swiping Week ahead has to say what you are swiping past.
///
/// Reported from the phone: "I found only one Constitution Day — where is the
/// midterm week?". A midterm week carries the same lessons as a teaching week,
/// and the only thing naming it was the screen's uppercase eyebrow, eleven
/// pixels above the title.
///
/// The exam weeks are no longer typed in by an admin: they are read out of the
/// timetable, from the exams the portal publishes in it — so this also proves
/// that derivation reaches the screen.
void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  /// From the fixed Monday clock of 5 October, the demo puts its exam session
  /// seven weeks out — Monday 23 to Friday 27 November — and one midterm paper
  /// nine days out, on Wednesday 14 October.
  final DateTime insideExams = DateTime(2026, 11, 23);
  final DateTime midtermDay = DateTime(2026, 10, 14);
  final DateTime teachingDay = DateTime(2026, 10, 6);

  testWidgets('exam week names itself on the day it covers', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(tester, WeekScreen(initialDate: insideExams));

    expect(
      find.text('EXAMS'),
      findsOneWidget,
      reason: 'the period has to be named on the page, not only in the eyebrow',
    );
    expect(
      find.text('23 November – 27 November'),
      findsOneWidget,
      reason: 'how long it runs is the next thing you want to know',
    );
    expect(
      find.text('3 exams'),
      findsOneWidget,
      reason: 'how many papers is the thing you scroll ahead to find out',
    );
  });

  testWidgets('a midterm says midterm, not exams', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(tester, WeekScreen(initialDate: midtermDay));

    expect(find.text('MIDTERM'), findsOneWidget);
    expect(find.text('1 exam'), findsOneWidget);
  });

  testWidgets('an ordinary teaching day says nothing', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(tester, WeekScreen(initialDate: teachingDay));

    expect(find.text('MIDTERM'), findsNothing);
    expect(find.text('EXAMS'), findsNothing);
    expect(
      find.text('Teaching'),
      findsNothing,
      reason: 'a banner that is always there is furniture and stops being read',
    );
  });
}
