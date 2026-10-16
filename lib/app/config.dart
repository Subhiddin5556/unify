/// Build-time configuration.
///
/// Demo mode is selected with `--dart-define=UNIFY_DEMO=true`. It swaps every
/// repository for an in-memory one, so the app runs with no Supabase, no
/// Firebase and no network at all.
abstract final class UnifyConfig {
  static const bool demo = bool.fromEnvironment('UNIFY_DEMO');

  /// Set from `env/dev.json` via `--dart-define-from-file`.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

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

  /// Without these, the app stays offline-only rather than failing to start.
  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
