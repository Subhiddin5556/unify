// A developer tool, not a test.
//
// Renders the Design Gallery and key screens to PNGs so the design can be
// reviewed without a device or an emulator. The file deliberately does **not**
// end in `_test.dart`, so `flutter test` ignores it; run it explicitly:
//
//     flutter test --update-goldens test/preview/render_previews.dart
//
// The images land in test/preview/out/ and are gitignored — they are for
// looking at, not for asserting against.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/features/gallery/components.dart';
import 'package:unify/features/gallery/foundations.dart';

import '../support/unify_test_app.dart';

/// Renders a slice of the gallery at phone width, as tall as it needs.
Future<void> _render(
  WidgetTester tester,
  String name,
  Widget child, {
  double height = 2400,
}) async {
  await pumpUnify(
    tester,
    ColoredBox(
      color: UColor.bg,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.s24,
            USpace.screenX,
            USpace.s24,
          ),
          child: child,
        ),
      ),
    ),
    size: Size(390, height),
  );
  // Not pumpAndSettle: the busy button's spinner repeats forever by design, so
  // the tree never settles. Advance a fixed amount instead, long enough for the
  // logo draw and the code-input fill to finish.
  await tester.pump();
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await expectLater(find.byType(ColoredBox).first, matchesGoldenFile('out/$name.png'));
}

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('foundations', (WidgetTester tester) async {
    await _render(tester, 'foundations', const GalleryFoundations(), height: 2000);
  });

  testWidgets('components', (WidgetTester tester) async {
    await _render(tester, 'components', const GalleryComponents(), height: 4600);
  });
}
