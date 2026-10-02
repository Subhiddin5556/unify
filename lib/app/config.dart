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

  /// Without these, the app stays offline-only rather than failing to start.
  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
