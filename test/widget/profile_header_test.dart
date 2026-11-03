import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/components/avatar.dart';
import 'package:unify/design/icons.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/profile/profile_screen.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

/// The photo at the top of Profile.
///
/// It is modelled on Telegram's: the picture fills the top of the display with
/// the student's name on it, a pull zooms it, scrolling takes it away and
/// leaves the name in a bar, and tapping it opens the photo full screen. Each
/// of those is one test here, and one of them — the pull — is a regression
/// test for a trap worth keeping written down: the first version of this
/// header stretched itself with `stretchConfiguration`, which works by
/// *consuming* the overscroll, and silently killed pull-to-refresh on the
/// screen it was added to.
TimetableData _data() => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  Uint8List? photo,
  FakeRepository? repository,
}) async {
  await pumpUnifyWithProviders(
    tester,
    const ProfileScreen(),
    repository: (repository ?? FakeRepository(data: _data()))
      ..photoBytes = photo,
  );
  await tester.pump(const Duration(milliseconds: 400));
}

/// Four pixels of PNG — enough for `Image.memory` to be handed something real.
///
/// Painted rather than committed as a fixture, so no real student's face lives
/// in the repository. It has to be built inside `runAsync`: `toImage` needs the
/// real event loop, and a widget test's fake one leaves the future hanging for
/// ever.
Future<Uint8List> _pixels() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 2, 2),
    Paint()..color = const Color(0xFF8E9AAF),
  );
  final ui.Image image = await recorder.endRecording().toImage(2, 2);
  final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    useInMemoryPreferences();
  });

  testWidgets('the name sits under the circle, and is said once', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    // One name in the tree, not one on the picture and another waiting in the
    // bar: the same text travels. Two would be a screen reader reading a
    // student their own name twice.
    expect(find.text('Shahzod Karimov'), findsOneWidget);
    // And the screen's old large title is gone: the name is the title.
    expect(find.text('Profile'), findsNothing);

    final double circleBottom = tester.getBottomLeft(find.byType(UAvatar)).dy;
    expect(
      tester.getTopLeft(find.text('Shahzod Karimov')).dy,
      greaterThanOrEqualTo(circleBottom),
      reason: 'the name goes under the circle, not beside or over it',
    );
  });

  testWidgets('scrolling takes the photo away and keeps the name', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();

    expect(find.text('Shahzod Karimov'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Shahzod Karimov')).dy,
      lessThan(60),
      reason: 'once the photo has gone the name belongs in the top bar',
    );
  });

  testWidgets('a pull still syncs', (WidgetTester tester) async {
    // The regression this file exists for. A header that stretches by eating
    // the overscroll leaves `CupertinoSliverRefreshControl` with nothing to
    // open, and the gesture every other screen answers does nothing here.
    final FakeRepository repository = FakeRepository(data: _data());
    await _pump(tester, repository: repository);
    final int before = repository.syncs;

    final TestGesture pull = await tester.startGesture(const Offset(195, 500));
    // Past the touch slop, then the pull itself.
    await pull.moveBy(const Offset(0, 40));
    await tester.pump();
    await pull.moveBy(const Offset(0, 220));
    await tester.pump();
    await pull.up();
    await tester.pumpAndSettle();

    expect(repository.syncs, greaterThan(before));
  });

  testWidgets('tapping the photo opens it full screen, and closes again', (
    WidgetTester tester,
  ) async {
    await _pump(tester, photo: await tester.runAsync(_pixels));

    await tester.tap(find.byType(UAvatar));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byIcon(UIcons.close));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('initials are not a photo, and open nothing', (
    WidgetTester tester,
  ) async {
    // Plenty of portal accounts have no picture. Tapping two grey letters
    // should not push a full-screen view of two grey letters.
    await _pump(tester);

    expect(find.text('SK'), findsOneWidget);
    await tester.tap(find.byType(UAvatar));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('the student code copies, and says so', (
    WidgetTester tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pump(tester);

    await tester.tap(find.text('210145'));
    await tester.pumpAndSettle();

    expect(copied, '210145');
    expect(find.text('Copied'), findsOneWidget);

    // The toast dismisses itself three seconds later, and a test that ends
    // before it does ends with a timer still pending.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Copied'), findsNothing);
  });
}
