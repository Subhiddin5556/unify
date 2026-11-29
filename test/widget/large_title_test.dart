import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/large_title_scaffold.dart';
import 'package:unify/design/typography.dart';

import '../support/unify_test_app.dart';

/// The large title, against the names the portal really sends.
///
/// Reported from the phone: "on click some courses names are long they don't
/// fit". The course screen takes its title from the course, the title was one
/// line with an ellipsis, and a student opening "Mathematical analysis
/// (Calculus)" was shown "Mathematical analys…" — the heading of the screen
/// they had just chosen, with the part naming it missing.
Future<void> _pump(WidgetTester tester, String title) => pumpUnify(
  tester,
  ULargeTitleScaffold(title: title, slivers: const <Widget>[]),
);

RenderParagraph _title(WidgetTester tester, String text) {
  // Two of them: the large title and the small one in the bar, which is
  // always in the tree and faded out. The large one is the taller.
  final List<RenderParagraph> found = tester
      .renderObjectList<RenderParagraph>(find.text(text))
      .toList();
  found.sort(
    (RenderParagraph a, RenderParagraph b) =>
        b.size.height.compareTo(a.size.height),
  );
  return found.first;
}

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('a short title is left exactly as it was', (
    WidgetTester tester,
  ) async {
    await _pump(tester, 'Grades');

    final RenderParagraph title = _title(tester, 'Grades');
    expect(title.text.style?.fontSize, UText.largeTitle.fontSize);
    expect(title.didExceedMaxLines, isFalse);
  });

  testWidgets('a course name too long for a line wraps at full size', (
    WidgetTester tester,
  ) async {
    // The name that was being cut. It is nowhere near fitting on one line at
    // 34pt, and shrinking it that far would make the heading smaller than
    // the body under it — so it takes the second line and keeps its size.
    const String name = 'Mathematical analysis (Calculus)';
    await _pump(tester, name);

    final RenderParagraph title = _title(tester, name);
    expect(title.maxLines, 2);
    expect(title.text.style?.fontSize, UText.largeTitle.fontSize);
    expect(
      title.didExceedMaxLines,
      isFalse,
      reason: 'the whole name is on screen',
    );
  });

  testWidgets('one that almost fits shrinks rather than wrapping', (
    WidgetTester tester,
  ) async {
    // Within a fifth of the width is close enough that giving way on size
    // reads better than a second line carrying one word.
    const String name = 'Information technology I';
    await _pump(tester, name);

    final RenderParagraph title = _title(tester, name);
    expect(title.maxLines, 1);
    expect(title.text.style!.fontSize!, lessThan(UText.largeTitle.fontSize!));
    expect(title.didExceedMaxLines, isFalse);
  });

  testWidgets('one too long for any one line takes a second', (
    WidgetTester tester,
  ) async {
    const String name = 'Fundamentals of Biotechnology and Genetic Engineering';
    await _pump(tester, name);

    final RenderParagraph title = _title(tester, name);
    expect(title.maxLines, 2);
    expect(
      title.didExceedMaxLines,
      isFalse,
      reason: 'fifty-three characters still fit, on two lines at the floor',
    );
  });

  testWidgets('and the header grows to hold it', (WidgetTester tester) async {
    await _pump(tester, 'Grades');
    final double short = tester.getSize(find.byType(CustomScrollView)).height;
    expect(short, greaterThan(0));

    // The extent is what the delegate is asked for, so compare the two
    // directly rather than measuring a sliver that fills the screen either
    // way.
    expect(
      ULargeTitleScaffold.maxHeaderExtent(0, false, 2),
      greaterThan(ULargeTitleScaffold.maxHeaderExtent(0, false)),
    );
  });
}
