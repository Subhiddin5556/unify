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
  /// `env/portal.json` is still where it is maintained, and
  /// `--dart-define-from-file=env/portal.json` still wins over this, so
  /// rotating the key is still one file. What changed is that there is now a
  /// default, for the same reason the base URL has one: **the app has to work
  /// however it was built.**
  ///
  /// Without one, a build made by anything other than `build.sh` carried no
  /// key, and `PortalRepository.signIn` will not send a login it knows the
  /// portal must refuse — so sign-in never reached the portal at all. On
  /// Android that never showed, because `build.sh` is the only way an APK gets
  /// made here. On iOS it is the normal case: `--dart-define` reaches a
  /// `flutter build` and nothing else, so an Xcode Run, a Product → Archive,
  /// or any cloud builder that does not invoke `build.sh` produced an app whose
  /// sign-in screen could not talk to the portal. A release build says so, but
  /// quietly, and a release build is all iOS allows on a modern phone without
  /// a paid team — so it looked like iOS could not reach the API.
  ///
  /// This exposes nothing. `env/portal.json` is committed on purpose — the note
  /// in `.gitignore` gives the reasoning — and the key ships inside every
  /// binary regardless, so any installed copy of the app already contains it.
  /// The condition attached to that decision is unchanged and is not optional:
  /// **if this repository is ever made public, rotate the key first.**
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

  /// [versionLabel] and when it was built: "1.2.0 (6) · 29 Oct 21:04".
  static String get buildLabel =>
      buildStamp.isEmpty ? versionLabel : '$versionLabel · $buildStamp';
}
