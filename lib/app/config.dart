/// Build-time configuration.
///
/// There is no demo mode and no sample data: the university portal is the only
/// source the app has, and the only way in is a real student's own login.
abstract final class UnifyConfig {
  /// The university portal's mobile API.
  ///
  /// The base URL is public — it is the same host students log into in a
  /// browser — so it has a default and the app works without a config file.
  /// The shared API key is not in the repo: it lives in `env/portal.json`,
  /// which is gitignored, and is passed with
  /// `--dart-define-from-file=env/portal.json`.
  static const String portalBaseUrl = String.fromEnvironment(
    'PORTAL_BASE_URL',
    defaultValue: 'https://portal.dii.tj/api/mobile/',
  );

  static const String portalApiKey = String.fromEnvironment('PORTAL_API_KEY');

  /// Without the key the portal refuses every call, so the app says so once at
  /// the sign-in screen rather than failing a request at a time.
  static bool get hasPortal =>
      portalBaseUrl.isNotEmpty && portalApiKey.isNotEmpty;

  /// When this APK was built, stamped in by `build.sh`.
  ///
  /// Shown in Settings → About next to the version. Two builds of 1.1.0 are
  /// otherwise indistinguishable on a phone, which made "I installed it and
  /// the fix isn't there" impossible to answer without guessing.
  static const String buildStamp = String.fromEnvironment('UNIFY_BUILD');

  /// "1.1.0" on its own, or "1.1.0 · 4 Oct 17:26" when stamped.
  static String get versionLabel =>
      buildStamp.isEmpty ? version : '$version · $buildStamp';

  static const String version = '1.1.0';

}
