import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/data/stories/stories_providers.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/domain/models/story.dart';
import 'package:unify/features/stories/stories_row.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// The row above the Today feed, and the thing it must do most of the time:
/// **not be there**.
///
/// Stories live on a server the app does not own and cannot restart. Most
/// days it is reachable and has nothing to say; some days it is not
/// reachable at all. Both have to look like a timetable app that was never
/// given a story feature, because the alternative — an empty strip, or worse
/// a strip with an error in it — is a permanent advert for something broken
/// sitting above the one thing anybody opened the app for.
void main() {
  setUpAll(loadUnifyFonts);

  Story story({
    String id = 'one',
    String name = 'Barotov Otabek Shuhratovich',
    String short = 'Barotov Otabek',
  }) => Story(
    id: id,
    authorCode: '26070012',
    authorName: name,
    authorShortName: short,
    authorInitials: 'BO',
    text: 'Midterms move to Block B',
    style: const StoryStyle(),
    createdAt: kFixedNow.subtract(const Duration(hours: 2)),
    expiresAt: kFixedNow.add(const Duration(hours: 4)),
  );

  Future<void> pumpRow(WidgetTester tester, Stories stories) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = kPhone * 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          storiesProvider.overrideWith((Ref ref) async => stories),
        ],
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Localizations(
            locale: const Locale('en'),
            delegates: L.localizationsDelegates,
            child: MediaQuery(
              data: const MediaQueryData(),
              child: DefaultTextStyle(
                style: UText.body,
                child: const Align(
                  alignment: Alignment.topCenter,
                  child: StoriesRow(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('with no stories server, it takes up no space at all', (
    WidgetTester tester,
  ) async {
    await pumpRow(tester, Stories.unavailable);
    expect(tester.getSize(find.byType(StoriesRow)).height, 0);
  });

  testWidgets('with the server down, it takes up no space at all', (
    WidgetTester tester,
  ) async {
    // Indistinguishable from the case above, deliberately.
    await pumpRow(tester, Stories.unavailable);
    expect(tester.getSize(find.byType(StoriesRow)).height, 0);
  });

  testWidgets('with the server up and nothing posted, still nothing', (
    WidgetTester tester,
  ) async {
    // The row is absent rather than empty. An empty row looks broken.
    await pumpRow(tester, const Stories());
    expect(tester.getSize(find.byType(StoriesRow)).height, 0);
  });

  testWidgets('a student sees the stories and no way to post one', (
    WidgetTester tester,
  ) async {
    // canPublish defaults to false, which is the point: a build that forgets
    // to ask gets the student's view.
    await pumpRow(tester, Stories(items: <Story>[story()]));

    expect(tester.getSize(find.byType(StoriesRow)).height, greaterThan(0));
    // The short name, because the whole one does not fit under an avatar.
    expect(find.text('Barotov Otabek'), findsOneWidget);
    expect(find.text('Barotov Otabek Shuhratovich'), findsNothing);

    final L l10n = L.of(tester.element(find.byType(StoriesRow)));
    expect(
      find.text(l10n.storiesAdd),
      findsNothing,
      reason: 'a student was offered the composer',
    );
  });

  testWidgets('an admin gets the plus tile, first in the row', (
    WidgetTester tester,
  ) async {
    await pumpRow(tester, Stories(items: <Story>[story()], canPublish: true));
    final L l10n = L.of(tester.element(find.byType(StoriesRow)));

    expect(find.text(l10n.storiesAdd), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(l10n.storiesAdd)).dx,
      lessThan(tester.getTopLeft(find.text('Barotov Otabek')).dx),
      reason: 'the composer should be the first thing in the row',
    );
  });

  testWidgets('an admin with nothing posted still gets the plus tile', (
    WidgetTester tester,
  ) async {
    // The one case where the row appears with no stories in it: somebody has
    // to be able to post the first one.
    await pumpRow(tester, const Stories(canPublish: true));
    expect(tester.getSize(find.byType(StoriesRow)).height, greaterThan(0));
  });

  testWidgets('an expired story is dropped even if the server still sent it', (
    WidgetTester tester,
  ) async {
    final Story stale = Story(
      id: 'stale',
      authorCode: '26070012',
      authorName: 'Barotov Otabek',
      authorShortName: 'Barotov Otabek',
      authorInitials: 'BO',
      text: 'Over',
      style: const StoryStyle(),
      createdAt: kFixedNow.subtract(const Duration(hours: 5)),
      expiresAt: kFixedNow.subtract(const Duration(minutes: 1)),
    );
    await pumpRow(tester, Stories(items: <Story>[stale]));
    expect(tester.getSize(find.byType(StoriesRow)).height, 0);
  });
}
