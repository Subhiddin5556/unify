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

  /// When this APK was built, stamped in by `build.sh`.
  ///
  /// Shown in Settings → About next to the version. Two builds of one version
  /// are otherwise indistinguishable on a phone, which made "I installed it
  /// and the fix isn't there" impossible to answer without guessing.
  static const String buildStamp = String.fromEnvironment('UNIFY_BUILD');

  /// "1.2.0" on its own, or "1.2.0 · 4 Oct 17:26" when stamped.
  static String get versionLabel =>
      buildStamp.isEmpty ? version : '$version · $buildStamp';

  static const String version = '1.2.0';
}
