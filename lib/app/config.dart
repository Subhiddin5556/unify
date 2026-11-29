/// Build-time configuration.
///
/// There is no demo mode and no sample data: the university portal is the only
/// source the app has, and the only way in is a real student's own login.
abstract final class UnifyConfig {
  /// The university portal's mobile API.
  ///
  /// The base URL is public — it is the same host students log into in a
  /// browser — so it has a default and the app works without a config file.
  static const String portalBaseUrl = String.fromEnvironment(
    'PORTAL_BASE_URL',
    defaultValue: 'https://portal.dii.tj/api/mobile/',
  );

  /// The shared key that identifies Unify itself to the portal.
  ///
  /// `env/portal.json` is where it is maintained, and
  /// `--dart-define-from-file=env/portal.json` wins over this, so rotating the
  /// key is still one file. The default is here for the same reason the base
  /// URL has one: **the app has to work however it was built.**
  ///
  /// Without one, a build made by anything other than `build.sh` carries no
  /// key, and `PortalRepository.signIn` will not send a login it knows the
  /// portal must refuse — so sign-in never reaches the portal at all. On
  /// Android that never shows, because `build.sh` is the only way an APK gets
  /// made here. On iOS it is the normal case: `--dart-define` reaches a
  /// `flutter build` and nothing else, so an Xcode Run, a Product → Archive,
  /// or any cloud builder that does not invoke `build.sh` produces an app whose
  /// sign-in screen cannot talk to the portal. A release build says so, but
  /// quietly, and a release build is all iOS allows on a modern phone without
  /// a paid team — so it looks like iOS cannot reach the API.
  ///
  /// This exposes nothing that is not exposed already. `env/portal.json` is
  /// committed on purpose — the note in `.gitignore` gives the reasoning — and
  /// the key ships inside every binary regardless, so any installed copy of the
  /// app already contains it. The condition attached to that decision is not
  /// optional: **if this repository is ever made public, rotate the key first.**
  static const String portalApiKey = String.fromEnvironment(
    'PORTAL_API_KEY',
    defaultValue: 'dii-mobile-2026',
  );

  /// When this build was made, stamped in by `build.sh`.
  ///
  /// Two builds of one version are otherwise indistinguishable on a phone,
  /// which made "I installed it and the fix isn't there" impossible to answer
  /// without guessing. [buildNumber] is the short form of that answer and the
  /// one Settings → About shows; this is the long one, kept for when a number
  /// is not enough.
  static const String buildStamp = String.fromEnvironment('UNIFY_BUILD');

  /// The version a student reads, and the one the portal team sees in the
  /// `User-Agent`.
  ///
  /// `pubspec.yaml` is where it is maintained — it is already the version
  /// Android and iOS ship — and `build.sh` passes it through, so editing that
  /// one line is the whole of releasing 1.3.0. [pubspecVersion] is the fallback
  /// for a build that did not come through `build.sh`, for the same reason
  /// [portalApiKey] has one, and `test/domain/version_test.dart` keeps the two
  /// in step so the fallback cannot quietly go stale.
  static const String version = String.fromEnvironment(
    'UNIFY_VERSION',
    defaultValue: pubspecVersion,
  );

  /// The `1.2.0` of `pubspec.yaml`'s `version: 1.2.0+5`, written out again
  /// because a `const` cannot read a file. Change it in both places — the test
  /// named above fails until you do.
  static const String pubspecVersion = '1.2.0';

  /// Which build of that version this is: the `+5` in `pubspec.yaml`, which
  /// `build.sh` adds one to every time it builds.
  ///
  /// This is the half that was missing. The version itself never moves — it is
  /// a decision about what a release contains, not something a build makes —
  /// so every APK ever built here called itself 1.2.0, and the only way to tell
  /// a fresh install from the copy already on the phone was to go looking for
  /// the fix and hope. Empty in a build that did not come through `build.sh`,
  /// where there is no number to be honest about.
  static const String buildNumber = String.fromEnvironment(
    'UNIFY_BUILD_NUMBER',
  );

  /// "1.2.0", or "1.2.0 (6)" once `build.sh` has numbered it.
  static String get versionLabel =>
      buildNumber.isEmpty ? version : '$version ($buildNumber)';

  /// The published **Privacy Policy** — the link under the Sign in button,
  /// and the row in Profile.
  ///
  /// Play's User Data policy asks for this one in the Play Console *and*
  /// inside the app, of every app, including one that collects nothing.
  ///
  /// **This is the second host in `lib/`, and it is not free.** The privacy
  /// policy tells students, and Google Play's Data safety form, that
  /// `portal.dii.tj` is the only host Unify connects to;
  /// `test/domain/privacy_claims_test.dart` greps every URL out of `lib/` and
  /// fails when a host appears that is not named there. These two are allowed
  /// by name and with a reason — documents a student taps to read, fetched by
  /// the system's own browser on that tap, never by Unify and never with
  /// anything of theirs attached, which `privacySendsBody` says in as many
  /// words. Nothing else gets the same exemption without the same paragraph.
  static const String legalUrl =
      'https://invalidregistereduser.github.io/privacy-policy/';

  /// The published terms of use.
  ///
  /// A second page, as of 24 November 2026. Both links used to land here on
  /// [legalUrl] because there was only one page, which meant "Terms of use"
  /// opened a privacy policy — a link that lies is worse than a link that is
  /// missing.
  static const String termsUrl =
      'https://invalidregistereduser.github.io/terms-of-use/';

  /// Whether a link out of the app opens inside it.
  ///
  /// `in_app` is an `SFSafariViewController` on iOS and a Chrome Custom Tab on
  /// Android — the student stays in Unify, and still sees the address bar the
  /// policy screen's reasoning depends on. `external` hands the URL to the
  /// phone's own browser instead, which is what every other link in the app
  /// has always done.
  ///
  /// A string rather than a `bool` because that is what the build passes:
  /// `--dart-define=LINK_OPEN_MODE=external`. Anything that is not exactly
  /// `external` reads as `in_app`, so a typo in a build script cannot quietly
  /// send a student out of the app.
  static const String linkOpenMode = String.fromEnvironment(
    'LINK_OPEN_MODE',
    defaultValue: 'in_app',
  );

  /// [linkOpenMode], decided.
  static bool get opensLinksInApp => linkOpenMode != 'external';

  /// Whether **Contact developer** is shown at all.
  ///
  /// Built, and off. The row works — `contactDeveloper` opens the phone's own
  /// mail app with the address, a subject and the build already in it — but it
  /// is not on screen anywhere while this is false, which is the state the
  /// first store submission goes out in. `test/widget/contact_hidden_test.dart`
  /// holds the flag to that, by walking the whole of Profile looking for the
  /// row: a flag is only off until somebody adds a second call site that does
  /// not read it.
  ///
  /// `CONTACT_DEVELOPER_ENABLED` in the review checklist. Named for Dart here
  /// rather than for the checklist, because `flutter_lints`'
  /// `constant_identifier_names` rules the shouting version out.
  static const bool contactDeveloperEnabled = false;

  /// Where a student's message goes when [contactDeveloperEnabled] is true.
  ///
  /// **Empty, and supplied at build time.** It used to be a personal address
  /// written here, which put it in a public repository for a feature that is
  /// switched off — and which nobody had to add, because the day the flag is
  /// turned on is the day the address is decided.
  ///
  /// Pass it like the portal key, in `env/portal.json`:
  ///
  /// ```jsonc
  /// { "CONTACT_EMAIL": "<an address the university owns>" }
  /// ```
  ///
  /// With none, [contactReachable] is false and the row cannot appear
  /// whatever the flag says: a `mailto:` to nobody is worse than no row.
  static const String contactEmail = String.fromEnvironment('CONTACT_EMAIL');

  /// Whether **Contact developer** can be shown: switched on, with somewhere
  /// for the message to go.
  ///
  /// Both, rather than the flag alone. A flag that can be true while the
  /// address is empty is a row that opens an empty draft, and the two were
  /// separate constants in separate files precisely so one of them could be
  /// changed without the other.
  static bool get contactReachable =>
      contactDeveloperEnabled && contactEmail.trim().isNotEmpty;

  /// [versionLabel] and when it was built: "1.2.0 (6) · 29 Oct 21:04".
  static String get buildLabel =>
      buildStamp.isEmpty ? versionLabel : '$versionLabel · $buildStamp';
}
