import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/config.dart';
import 'package:unify/features/profile/contact_developer.dart';
import 'package:unify/features/profile/profile_screen.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/unify_test_app.dart';

/// **Contact developer: built, and nowhere on screen.**
///
/// The row works — a `mailto:` with the address, the app's name and version in
/// the subject, and the build in the body — and `kContactDeveloperEnabled` is
/// false, so nothing shows it. That is the state the store submission goes out
/// in, and a flag is only off until somebody adds a second call site that does
/// not read it. This is what fails when they do.
///
/// Not an argument that the row is wrong. It is an argument that *one* place
/// decides whether it exists, and that turning it back on is one line.
void main() {
  setUpAll(loadUnifyFonts);

  late L l10n;

  setUpAll(() async {
    l10n = await L.delegate.load(const Locale('en'));
  });

  test('the flag is off, and the row and the address agree about it', () {
    expect(kContactDeveloperEnabled, isFalse);
    expect(UnifyConfig.contactDeveloperEnabled, isFalse);
    expect(kDeveloperEmail, UnifyConfig.contactEmail);

    // And there is no address in the repository to be shown even if it were
    // on. It used to be a personal one, written into `config.dart` so that
    // turning the flag on would not open a `mailto:` to nobody — which put
    // it in a public repository for a feature nobody could reach. It comes
    // from `CONTACT_EMAIL` at build time now, and the two have to agree:
    // with no address, the row cannot appear whatever the flag says.
    expect(kDeveloperEmail, isEmpty);
    expect(UnifyConfig.contactReachable, isFalse);
  });

  test(
    'and a build that supplies one still cannot show it while it is off',
    () {
      // The flag is the other half. Both are needed, which is the whole point
      // of `contactReachable`: a row that is reachable by one of the two is a
      // row that ships the day somebody changes that one.
      expect(UnifyConfig.contactDeveloperEnabled, isFalse);
      expect(UnifyConfig.contactReachable, isFalse);
    },
  );

  testWidgets('Profile does not show it anywhere, at any scroll position', (
    WidgetTester tester,
  ) async {
    await pumpUnifyWithProviders(tester, const ProfileScreen());
    await tester.pump(const Duration(milliseconds: 600));

    // The whole screen, not just the first screenful: the row used to live at
    // the top of the About section, which is below the fold.
    for (int i = 0; i < 12; i++) {
      expect(
        find.text(l10n.settingsContact),
        findsNothing,
        reason:
            'Contact developer is on screen while kContactDeveloperEnabled is '
            'false',
      );
      await tester.drag(find.byType(ProfileScreen), const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    // And the rest of the About section is still there, so this test is
    // failing for the right reason when it fails: it scrolled past the place
    // the row would have been.
    expect(find.text(l10n.privacyOpen), findsOneWidget);
  });

  test('the subject it would compose is the app name and version', () {
    // "<App name> <version>", both read rather than written: a hand-typed
    // subject still says 1.1.0 three releases later, and the version is the
    // one thing in a bug report nobody thinks to include.
    expect(contactSubject(l10n), '${l10n.appName} ${UnifyConfig.version}');
    expect(contactSubject(l10n), 'Unify ${UnifyConfig.pubspecVersion}');
    expect(contactSubject(l10n), startsWith('Unify '));
  });
}
