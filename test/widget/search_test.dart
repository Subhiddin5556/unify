import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/lesson_row.dart';
import 'package:unify/design/components/text_field.dart';
import 'package:unify/features/search/search_screen.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

/// Search, from the magnifier in Week through to the lesson it finds.
///
/// The point of the feature is the round trip: type a subject, see when it
/// next is, tap it, and read the whole of it — the room, who teaches it, and
/// what the register says — without having to navigate to the day first. The
/// day is still one tap further on, from the sheet.
void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  Future<void> openSearch(WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const WeekScreen());
    await tester.tap(find.byType(WeekScreen).first);
    // The magnifier is the only pressable in the top bar.
    await tester.tap(find.bySemanticsLabel('Open search'));
    await tester.pumpAndSettle();
  }

  testWidgets('the magnifier opens search, which asks for nothing first', (
    WidgetTester tester,
  ) async {
    await openSearch(tester);

    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.text('Find a class in the next four weeks.'), findsOneWidget);
    expect(find.byType(UTextField), findsOneWidget);
  });

  testWidgets('typing a subject lists it under the day it next happens', (
    WidgetTester tester,
  ) async {
    await openSearch(tester);

    // The demo timetable's subjects are stable; Data Structures runs on the
    // Monday the test clock is fixed to.
    await tester.enterText(find.byType(UTextField), 'data');
    await tester.pumpAndSettle();

    expect(find.text('Data Structures'), findsWidgets);
    expect(
      find.textContaining('Monday'),
      findsWidgets,
      reason: 'a result has to say which day it is on',
    );
  });

  testWidgets('a query that matches nothing says so, with the query in it', (
    WidgetTester tester,
  ) async {
    await openSearch(tester);

    await tester.enterText(find.byType(UTextField), 'underwater basket');
    await tester.pumpAndSettle();

    expect(find.textContaining('underwater basket'), findsWidgets);
    expect(
      find.text("Try a subject, a teacher's name or a room number."),
      findsOneWidget,
    );
  });

  for (final (String what, Size size, double scale) in <(String, Size, double)>[
    ('1.3x text', kPhone, 1.3),
    ('a 360x640 screen', const Size(360, 640), 1),
  ]) {
    testWidgets('a list of results survives $what', (
      WidgetTester tester,
    ) async {
      // Results are the part the empty screen does not exercise: a lesson row
      // inside a card inside a list, which is where a layout gives way.
      await pumpUnifyWithProviders(
        tester,
        const SearchScreen(),
        size: size,
        textScale: scale,
      );
      await tester.enterText(find.byType(UTextField), 'a');
      await tester.pumpAndSettle();

      expect(find.byType(ULessonRow), findsWidgets);
      expect(
        tester.takeException(),
        isNull,
        reason: 'search results overflowed at $what',
      );
    });
  }

  testWidgets('tapping a result opens the lesson, in full', (
    WidgetTester tester,
  ) async {
    await openSearch(tester);

    await tester.enterText(find.byType(UTextField), 'data');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Data Structures').first);
    await tester.pumpAndSettle();

    // The things a result row cannot fit, which are the reason for tapping it.
    expect(
      find.text('Prof. Adrian Holt'),
      findsOneWidget,
      reason: 'the sheet is what a tap is for: who teaches it, and where',
    );
    expect(find.text('Teacher'), findsOneWidget);
    expect(
      find.byType(SearchScreen),
      findsOneWidget,
      reason: 'and the results are still behind it, to carry on searching',
    );
  });

  testWidgets('and closing it leaves the search where it was', (
    WidgetTester tester,
  ) async {
    await openSearch(tester);

    await tester.enterText(find.byType(UTextField), 'data');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Data Structures').first);
    await tester.pumpAndSettle();

    // Dismiss the sheet by tapping the scrim above it.
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();

    expect(
      find.byType(SearchScreen),
      findsOneWidget,
      reason: 'reading one result must not end the search',
    );
    expect(
      find.text('Prof. Adrian Holt'),
      findsNothing,
      reason: 'and the sheet is gone',
    );
  });
}
