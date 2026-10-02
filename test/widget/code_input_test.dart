import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/checkmark.dart';
import 'package:unify/design/components/code_input.dart';
import 'package:unify/design/tokens.dart';

import '../support/unify_test_app.dart';

/// Every visible character, in render order.
List<String> _characters(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((Text t) => t.data ?? '')
    .where((String s) => s.isNotEmpty)
    .toList(growable: false);

void main() {
  setUpAll(loadUnifyFonts);

  Future<TextEditingController> pumpInput(
    WidgetTester tester, {
    String text = '',
    UCodeStatus status = UCodeStatus.idle,
  }) async {
    final TextEditingController controller = TextEditingController(text: text);
    addTearDown(controller.dispose);
    await pumpUnify(
      tester,
      Center(
        child: Padding(
          padding: const EdgeInsets.all(USpace.screenX),
          child: UCodeInput(
            controller: controller,
            status: status,
            autofocus: false,
          ),
        ),
      ),
    );
    await tester.pump();
    return controller;
  }

  group('six boxes', () {
    testWidgets('shows one character per box', (WidgetTester tester) async {
      await pumpInput(tester, text: 'DEMO26');
      // Six separate glyphs, not one run of text.
      expect(_characters(tester), <String>['D', 'E', 'M', 'O', '2', '6']);
    });

    testWidgets('empty boxes show nothing', (WidgetTester tester) async {
      await pumpInput(tester);
      expect(_characters(tester), isEmpty);
    });

    testWidgets('a partial code fills from the left', (WidgetTester tester) async {
      await pumpInput(tester, text: 'DEM');
      expect(_characters(tester), <String>['D', 'E', 'M']);
    });
  });

  group('the hidden admin path', () {
    testWidgets('past six characters the boxes merge into one field', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = await pumpInput(
        tester,
        text: 'DEMO26',
      );
      expect(_characters(tester), hasLength(6));

      // A seventh character is what opens the long field. A student never
      // types one, which is what keeps the path invisible.
      controller.text = 'UNIFYADMIN2026';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(_characters(tester), <String>['UNIFYADMIN2026']);
    });

    testWidgets('dropping back to six characters splits them again', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = await pumpInput(
        tester,
        text: 'UNIFYADMIN2026',
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(_characters(tester), hasLength(1));

      controller.text = 'DEMO26';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(_characters(tester), hasLength(6));
    });
  });

  group('typing and pasting', () {
    testWidgets('a pasted code survives spaces, dashes and lower case', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = await pumpInput(tester);
      await tester.tap(find.byType(UCodeInput));
      await tester.pump();

      // What a student actually pastes out of a message.
      tester.testTextInput.enterText(' demo-26 ');
      await tester.pump();

      expect(controller.text, 'DEMO26');
      expect(_characters(tester), <String>['D', 'E', 'M', 'O', '2', '6']);
    });

    testWidgets('input is capped at the admin code length', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = await pumpInput(tester);
      await tester.tap(find.byType(UCodeInput));
      await tester.pump();

      tester.testTextInput.enterText('A' * 60);
      await tester.pump();

      expect(controller.text.length, UCodeInput.maxLength);
    });

    testWidgets('the formatter is the one place normalisation happens', (
      WidgetTester tester,
    ) async {
      const UCodeFormatter formatter = UCodeFormatter(maxLength: 32);
      final TextEditingValue result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: 'cs-2a 26!'),
      );
      expect(result.text, 'CS2A26');
      // The caret ends up after the text, not stranded mid-string.
      expect(result.selection.baseOffset, 'CS2A26'.length);
    });
  });

  group('states', () {
    testWidgets('a rejected code shakes', (WidgetTester tester) async {
      await pumpInput(tester, text: 'XXXXXX');
      final Offset settled = tester.getTopLeft(find.byType(UCodeInput));

      await pumpInput(tester, text: 'XXXXXX', status: UCodeStatus.error);
      // Mid-shake the field is displaced horizontally.
      await tester.pump(const Duration(milliseconds: 60));
      final Finder shaken = find.descendant(
        of: find.byType(UCodeInput),
        matching: find.byType(Transform),
      );
      expect(shaken, findsWidgets);

      // And it settles back to exactly where it started.
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.getTopLeft(find.byType(UCodeInput)), settled);
    });

    testWidgets('an accepted code hands the characters over to a checkmark', (
      WidgetTester tester,
    ) async {
      await pumpInput(tester, text: 'DEMO26', status: UCodeStatus.accepted);
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.byType(UCheckmark), findsOneWidget);

      // The characters are faded out rather than removed, so presence in the
      // tree proves nothing — their effective opacity is what matters.
      final double effective = tester
          .widgetList<Opacity>(
            find.ancestor(
              of: find.text('D'),
              matching: find.byType(Opacity),
            ),
          )
          .fold<double>(1, (double acc, Opacity o) => acc * o.opacity);
      expect(effective, 0);
    });
  });
}
