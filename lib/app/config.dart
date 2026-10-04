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
