import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/features/updates/updates_screen.dart';

import '../support/unify_test_app.dart';

/// A long announcement has to be readable.
///
/// Reported from the phone: "when I type a long message it prints some line and
/// puts …". The body was clamped at three lines with an ellipsis, and these
/// cards were only tappable when they had a day to open — which announcements
/// never have. So a long announcement could not be read at all, anywhere.
const String _long =
    'The seminar on Thursday has moved to the main hall because the usual room '
    'is being repainted this week. Please bring the printed handout from last '
    'session, and if you have not yet submitted the second assignment it can '
    'still be handed in at the start of class without penalty. Anyone who '
    'needs the recording of last week should ask at the department office.';

Future<void> _pumpFeed(
  WidgetTester tester,
  List<UpdateItem> items, {
  double textScale = 1,
}) async {
  await pumpUnify(
    tester,
    ProviderScope(
      // ignore: always_specify_types — Override is not exported.
      overrides: [
        nowProvider.overrideWithValue(() => kFixedNow),
        updatesProvider.overrideWith((Ref ref) async* { yield items; }),
      ],
      child: const UpdatesScreen(),
    ),
    textScale: textScale,
  );
  // Discrete pumps, as the shared helper does: the feed holds a clock timer
  // that pumpAndSettle will not drain, and the binding then fails the test for
  // a timer that is simply still ticking.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

UpdateItem _announcement(String body) => UpdateItem(
  id: 'a1',
  kind: UpdateKind.announcement,
  title: 'Room change',
  body: body,
  createdAt: kFixedNow.subtract(const Duration(hours: 2)),
);

/// A long message typed into the *title* instead of the body. This is what was
/// actually reported — two lines, an ellipsis, and nothing to tap — and the
/// first fix missed it by only ever measuring the body.
const String _longTitle =
    'Thursday seminar has moved to the main hall for the rest of the month '
    'while the usual room is repainted, please tell anyone who misses this';

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('a long title can be opened too', (WidgetTester tester) async {
    await _pumpFeed(tester, <UpdateItem>[
      UpdateItem(
        id: 'a2',
        kind: UpdateKind.announcement,
        title: _longTitle,
        body: '',
        createdAt: kFixedNow,
      ),
    ]);

    expect(
      find.text('More'),
      findsOneWidget,
      reason: 'a title clipped at two lines is just as unreadable as a body',
    );

    await tester.tap(find.text('More'));
    await tester.pump();

    expect(
      tester
          .renderObject<RenderParagraph>(find.text(_longTitle))
          .didExceedMaxLines,
      isFalse,
    );
  });

  testWidgets('a short title with no body offers nothing', (
    WidgetTester tester,
  ) async {
    await _pumpFeed(tester, <UpdateItem>[
      UpdateItem(
        id: 'a3',
        kind: UpdateKind.announcement,
        title: 'Room change',
        body: '',
        createdAt: kFixedNow,
      ),
    ]);

    expect(find.text('More'), findsNothing);
  });

  testWidgets('a long announcement offers to show the rest', (
    WidgetTester tester,
  ) async {
    await _pumpFeed(tester, <UpdateItem>[_announcement(_long)]);

    expect(find.text('More'), findsOneWidget);

    final RenderParagraph collapsed = tester.renderObject<RenderParagraph>(
      find.text(_long),
    );
    expect(
      collapsed.didExceedMaxLines,
      isTrue,
      reason: 'it starts collapsed, which is what makes More meaningful',
    );
  });

  testWidgets('and shows all of it when tapped', (WidgetTester tester) async {
    await _pumpFeed(tester, <UpdateItem>[_announcement(_long)]);

    await tester.tap(find.text('More'));
    await tester.pump();

    final RenderParagraph expanded = tester.renderObject<RenderParagraph>(
      find.text(_long),
    );
    expect(
      expanded.didExceedMaxLines,
      isFalse,
      reason: 'nothing of the message may be cut once expanded',
    );
    expect(find.text('Less'), findsOneWidget);
  });

  testWidgets('and collapses again', (WidgetTester tester) async {
    await _pumpFeed(tester, <UpdateItem>[_announcement(_long)]);

    await tester.tap(find.text('More'));
    await tester.pump();
    await tester.tap(find.text('Less'));
    await tester.pump();

    expect(find.text('More'), findsOneWidget);
  });

  testWidgets('a short announcement is not offered a More it does not need', (
    WidgetTester tester,
  ) async {
    await _pumpFeed(tester, <UpdateItem>[_announcement('Bring a laptop.')]);

    expect(find.text('More'), findsNothing);
    expect(find.text('Bring a laptop.'), findsOneWidget);
  });

  testWidgets('expanded, every line of the body is actually painted', (
    WidgetTester tester,
  ) async {
    // didExceedMaxLines only says the painter was not asked to stop. This
    // checks the stronger thing: that the height on screen is the height the
    // whole message needs, so nothing is cut off the bottom.
    await _pumpFeed(tester, <UpdateItem>[_announcement(_long)]);
    await tester.tap(find.text('More'));
    await tester.pump();

    final RenderParagraph painted = tester.renderObject<RenderParagraph>(
      find.text(_long),
    );
    final TextPainter whole = TextPainter(
      text: TextSpan(text: _long, style: painted.text.style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: painted.size.width);

    expect(
      painted.size.height,
      closeTo(whole.height, 1),
      reason: 'the card must be as tall as the full message, not clipped',
    );
    whole.dispose();
  });

  testWidgets('at 1.3x text, where more messages overflow, it still works', (
    WidgetTester tester,
  ) async {
    // Readme §4.3. Larger text clips sooner, so the measurement has to be made
    // at the scale actually in use rather than assumed at 1.0.
    await _pumpFeed(
      tester,
      <UpdateItem>[_announcement(_long)],
      textScale: 1.3,
    );

    expect(find.text('More'), findsOneWidget);
    await tester.tap(find.text('More'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      tester.renderObject<RenderParagraph>(find.text(_long)).didExceedMaxLines,
      isFalse,
    );
  });
}
