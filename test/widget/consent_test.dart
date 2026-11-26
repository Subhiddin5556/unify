import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/config.dart';
import 'package:unify/app/links.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/design/components/buttons.dart';
import 'package:unify/design/components/toggle.dart';
import 'package:unify/design/tokens.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/features/auth/consent_line.dart';
import 'package:unify/features/auth/sign_in_screen.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// The line under the Sign in button, and the two links in it.
///
/// Three separate promises, and all three are the kind that rot quietly:
///
/// * the **sentence** is exact. "By continuing, you agree to our Terms of
///   Service and Privacy Policy." is what was asked for, word for word, and a
///   translation file is one careless edit away from saying something else.
/// * **tapping Sign in is the agreement.** No checkbox, pre-ticked or
///   otherwise — a pre-ticked box is consent nobody gave, and an unticked one
///   is a second thing to do before the one thing this screen is for.
/// * the links **go somewhere**, and somewhere nameable. A link that opens
///   nothing looks exactly like a link that works, from across a room.
void main() {
  setUpAll(loadUnifyFonts);

  /// Every URL [LinkOpener] was asked for, and how.
  final List<(Uri uri, LinkOpenMode? mode)> opened = <(Uri, LinkOpenMode?)>[];

  setUp(opened.clear);

  Future<void> pumpSignIn(WidgetTester tester, {bool opens = true}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = kPhone * 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          repositoryProvider.overrideWithValue(
            sampleRepository(kFixedNow, signedIn: false),
          ),
          linkOpenerProvider.overrideWithValue(
            _RecordingOpener(opened, opens: opens),
          ),
        ],
        child: Consumer(
          builder: (BuildContext context, WidgetRef ref, _) =>
              MaterialApp.router(
                theme: buildUnifyTheme(),
                locale: const Locale('en'),
                localizationsDelegates: L.localizationsDelegates,
                supportedLocales: L.supportedLocales,
                routerConfig: ref.watch(routerProvider),
                builder: (BuildContext context, Widget? child) =>
                    DefaultTextStyle(
                      style: UText.body,
                      child: child ?? const SizedBox.shrink(),
                    ),
              ),
        ),
      ),
    );
    await tester.pump();
    // The form appears once the mark has finished drawing.
    await tester.pump(const Duration(milliseconds: 1200));
  }

  /// The rendered consent sentence, spans and all.
  RichText consentText(WidgetTester tester) => tester.widget<RichText>(
    find.descendant(
      of: find.byType(SignInConsent),
      matching: find.byType(RichText),
    ),
  );

  /// Taps the span whose text is [label], wherever it sits in the sentence.
  Future<void> tapLink(WidgetTester tester, String label) async {
    final RichText text = consentText(tester);
    TextSpan? found;
    text.text.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.text == label) {
        found = span;
        return false;
      }
      return true;
    });
    expect(found, isNotNull, reason: 'no span reads "$label"');
    expect(
      found!.recognizer,
      isA<TapGestureRecognizer>(),
      reason: '"$label" is drawn as a link and does nothing when tapped',
    );
    (found!.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pump();
  }

  testWidgets('the sentence is the one that was asked for, exactly', (
    WidgetTester tester,
  ) async {
    await pumpSignIn(tester);

    expect(
      consentText(tester).text.toPlainText(),
      'By continuing, you agree to our Terms of Service and Privacy Policy.',
    );
  });

  testWidgets('and it sits under the Sign in button', (
    WidgetTester tester,
  ) async {
    // Under, because the button is what agrees to it. Above it the sentence
    // would read as a label for the fields.
    await pumpSignIn(tester);

    final double button = tester.getBottomLeft(find.byType(UPrimaryButton)).dy;
    expect(
      tester.getTopLeft(find.byType(SignInConsent)).dy,
      greaterThan(button),
    );
  });

  testWidgets('both halves are blue, underlined and tappable', (
    WidgetTester tester,
  ) async {
    await pumpSignIn(tester);

    final Map<String, TextStyle?> styles = <String, TextStyle?>{};
    final Map<String, Object?> recognizers = <String, Object?>{};
    consentText(tester).text.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.text != null) {
        styles[span.text!] = span.style;
        recognizers[span.text!] = span.recognizer;
      }
      return true;
    });

    for (final String label in <String>['Terms of Service', 'Privacy Policy']) {
      expect(styles.containsKey(label), isTrue, reason: '$label is not a span');
      expect(
        styles[label]!.color,
        UColor.next,
        reason: '$label is not drawn in the app\'s blue',
      );
      expect(
        styles[label]!.decoration,
        TextDecoration.underline,
        reason:
            '$label is not underlined, and colour alone is not a signal to '
            'somebody who cannot see it',
      );
      expect(recognizers[label], isNotNull, reason: '$label is not tappable');
    }

    // And the rest of the sentence is not a link.
    expect(styles['By continuing, you agree to our ']?.decoration, isNull);
  });

  testWidgets('each link opens its own document', (WidgetTester tester) async {
    await pumpSignIn(tester);

    await tapLink(tester, 'Terms of Service');
    await tapLink(tester, 'Privacy Policy');

    expect(opened.length, 2);
    // Two pages now, in the order they were tapped. They pointed at one
    // page while only one existed, which meant a Terms link that opened a
    // privacy policy — a link that lies is worse than one that is missing.
    expect(opened[0].$1, Uri.parse(UnifyConfig.termsUrl));
    expect(opened[1].$1, Uri.parse(UnifyConfig.legalUrl));
    for (final (Uri uri, LinkOpenMode? mode) in opened) {
      expect(uri.scheme, 'https');
      // No mode passed: the screen does not choose, LINK_OPEN_MODE does.
      expect(mode, isNull);
    }
  });

  testWidgets('and say so when the page will not open', (
    WidgetTester tester,
  ) async {
    // A tap that does nothing at all is indistinguishable from a tap that
    // missed, and a student will keep trying.
    await pumpSignIn(tester, opens: false);
    await tapLink(tester, 'Privacy Policy');
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.text(
        L.of(tester.element(find.byType(SignInScreen))).signInLegalFailed,
      ),
      findsOneWidget,
    );

    // A toast shows itself for three seconds and then takes itself off the
    // overlay. Left running, that timer outlives the test.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('nothing on the screen is a checkbox', (
    WidgetTester tester,
  ) async {
    await pumpSignIn(tester);

    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    // "Stay signed in" is the one switch on this screen, and it is about the
    // keystore rather than about agreeing to anything.
    expect(find.byType(UToggle), findsOneWidget);
  });

  testWidgets('and the screen no longer tells anyone to use the portal login', (
    WidgetTester tester,
  ) async {
    // The sentence App Review reads as an app asking for somebody else's
    // credentials. The fields are labelled Username and Password, and Unify
    // has no account of its own, so nothing is lost by its going.
    await pumpSignIn(tester);

    expect(find.textContaining('student portal'), findsNothing);
    expect(find.textContaining('same username and password'), findsNothing);
  });

  group('the links themselves', () {
    test('point at two different documents', () {
      expect(ConsentLink.terms.target, Uri.parse(UnifyConfig.termsUrl));
      expect(ConsentLink.privacy.target, Uri.parse(UnifyConfig.legalUrl));
      expect(ConsentLink.terms.target, isNot(ConsentLink.privacy.target));
      expect(ConsentLink.terms.target.scheme, 'https');
      expect(ConsentLink.privacy.target.scheme, 'https');
    });

    test('open inside the app unless the build said otherwise', () {
      // LINK_OPEN_MODE, which this build does not set.
      expect(UnifyConfig.linkOpenMode, 'in_app');
      expect(LinkOpenMode.configured, LinkOpenMode.inApp);
      expect(UnifyConfig.opensLinksInApp, isTrue);
    });
  });
}

/// A [LinkOpener] that writes down what it was asked to open.
class _RecordingOpener extends LinkOpener {
  const _RecordingOpener(this.log, {required this.opens});

  final List<(Uri, LinkOpenMode?)> log;
  final bool opens;

  @override
  Future<bool> open(Uri uri, {LinkOpenMode? mode}) async {
    log.add((uri, mode));
    return opens;
  }
}
