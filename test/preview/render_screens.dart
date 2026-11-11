import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/features/profile/profile_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/features/today/today_screen.dart';
import 'package:unify/features/week/week_screen.dart';

import '../support/unify_test_app.dart';

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pump();
  for (int i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('out/$name.png'),
  );
}

void main() {
  setUpAll(() async {
    await loadUnifyFonts();
    // These are rendered, never asserted on. `test/preview/out/` is gitignored
    // — look at the pictures, do not fail a build over them — so on a fresh
    // clone there is nothing to compare against and five tests failed before
    // anybody had changed a line. Writing them every run is what the folder is
    // for, and it means `flutter test` passes the moment the repository is
    // cloned.
    autoUpdateGoldenFiles = true;
  });

  testWidgets('sign in', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const SignInScreen(), signedIn: false);
    await _shot(tester, 'screen_sign_in');
  });

  testWidgets('sign in, refused', (WidgetTester tester) async {
    // The error state, which is the one worth looking at: small red text
    // under the field it is about, that field's hairline in the same colour,
    // and nothing else on the screen moved.
    await pumpUnifyWithProviders(tester, const SignInScreen(), signedIn: false);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byType(EditableText).first, '210145');
    await tester.enterText(find.byType(EditableText).last, 'wrong');
    await tester.pump();
    await tester.tap(find.byType(UPrimaryButton));
    await tester.pumpAndSettle();
    await _shot(tester, 'screen_sign_in_refused');
  });

  testWidgets('today', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const TodayScreen());
    await _shot(tester, 'screen_today');
  });

  testWidgets('today, after the last class', (WidgetTester tester) async {
    // Eight in the evening: the hero has nothing left to count down to, and
    // tomorrow is said once, on the card that can open it.
    await pumpUnifyWithProviders(
      tester,
      const TodayScreen(),
      now: DateTime(2026, 10, 5, 20),
    );
    await _shot(tester, 'screen_today_done');
  });

  testWidgets('week', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const WeekScreen());
    await _shot(tester, 'screen_week');
  });

  testWidgets('profile', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await _shot(tester, 'screen_profile');
  });

  testWidgets('profile, with a photo on it', (WidgetTester tester) async {
    // The state most students are in: the portal has a picture of them. The
    // bytes are painted here rather than committed as a fixture, so nobody's
    // face lives in the repository.
    final Uint8List photo = await tester.runAsync(_portrait) ?? Uint8List(0);
    await pumpUnifyWithProviders(
      tester,
      const ProfileScreen(),
      repository: sampleRepository(kFixedNow)..photoBytes = photo,
    );
    // A codec runs on the real event loop, which a widget test does not have:
    // without this the picture is still decoding when the shot is taken, and
    // the header renders black. Precaching puts the decoded frame in the
    // image cache, where the header's own MemoryImage finds it at once.
    await tester.runAsync(
      () => precacheImage(
        MemoryImage(photo),
        tester.element(find.byType(ProfileScreen)),
      ),
    );
    await _shot(tester, 'screen_profile_photo');
  });

  testWidgets('profile, pulled down', (WidgetTester tester) async {
    // Telegram's pull: the picture stretches instead of a gap opening over it.
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    final TestGesture pull = await tester.startGesture(const Offset(195, 500));
    // Past the touch slop first, then the pull itself: one jump of the whole
    // distance is a drag the recognizer has not started yet.
    await pull.moveBy(const Offset(0, 40));
    await tester.pump();
    await pull.moveBy(const Offset(0, 180));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/screen_profile_pulled.png'),
    );
    await pull.up();
  });

  testWidgets('profile, half way up', (WidgetTester tester) async {
    // The middle of the travel, which is the whole point of the header: one
    // picture on its way to becoming the circle in the bar, with the name
    // under it on the same journey.
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -190));
    await tester.pumpAndSettle();
    await _shot(tester, 'screen_profile_morph');
  });

  testWidgets('profile, scrolled', (WidgetTester tester) async {
    // And the other end of the same travel: the photo gone, the name and a
    // small round copy of it left in the blurred bar.
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();
    await _shot(tester, 'screen_profile_scrolled');
  });

  testWidgets('absences left', (WidgetTester tester) async {
    // Reached the way a student reaches it, from the attendance card, so the
    // picture shows what a real tap lands on.
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('How many can I miss'));
    await tester.pumpAndSettle();
    await _shot(tester, 'screen_absences_left');
  });

  testWidgets('absences', (WidgetTester tester) async {
    // Where the absences are, over the list of when they were.
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Which lessons'));
    await tester.pumpAndSettle();
    await _shot(tester, 'screen_absences');
  });

  testWidgets('signing out, the question', (WidgetTester tester) async {
    // The one destructive thing a student can do in Unify, and the sheet that
    // asks before it happens. Worth a picture because the question wraps onto
    // two lines and the whole sheet has to still read as a question rather
    // than as a wall with a red button at the bottom of it.
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(find.text('Sign out'), 400);
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    // The row — the only "Sign out" on screen until the sheet adds its own.
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await _shot(tester, 'screen_sign_out');
  });

  testWidgets('sign in, portal silent', (WidgetTester tester) async {
    // The failure that is nobody's doing, said in a way that does not read as
    // a fourth red thing the student typed wrong.
    await pumpUnifyWithProviders(
      tester,
      const SignInScreen(),
      signedIn: false,
      repository: sampleRepository(kFixedNow, signedIn: false)
        ..signInResult = const SignInUnavailable(offline: false),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byType(EditableText).first, '210145');
    await tester.enterText(find.byType(EditableText).last, 'hunter2');
    await tester.pump();
    await tester.tap(find.byType(UPrimaryButton));
    await tester.pumpAndSettle();
    await _shot(tester, 'screen_sign_in_portal_silent');
  });

  testWidgets('shell', (WidgetTester tester) async {
    await pumpUnifyWithProviders(tester, const StudentShell());
    await _shot(tester, 'screen_shell');
  });
}

/// A stand-in portrait: a soft two-tone wash, painted at run time.
///
/// Anything with a light half and a dark half does the job the real thing has
/// to do here — prove the scrim keeps the name legible whatever is behind it.
Future<Uint8List> _portrait() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  const Size size = Size(600, 600);
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF8E9AAF), Color(0xFF2B2F38)],
      ).createShader(Offset.zero & size),
  );
  canvas.drawCircle(
    const Offset(300, 240),
    110,
    Paint()..color = const Color(0xFFE8D7C3),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(300, 560), width: 360, height: 300),
    Paint()..color = const Color(0xFF3A4252),
  );
  final ui.Image image = await recorder.endRecording().toImage(600, 600);
  final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
