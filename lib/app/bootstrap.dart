import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/cache/timetable_cache.dart';
import '../services/background/background_sync.dart';
import 'config.dart';

/// The things that have to exist before the first frame.
@immutable
class UnifyServices {
  const UnifyServices({required this.cache, this.client});

  final TimetableCache cache;

  /// Null in demo mode, and null when no Supabase keys are configured — in
  /// which case the app still runs, on demo data. Readme §9: Unify must work
  /// fully without a backend.
  final SupabaseClient? client;

  bool get hasBackend => client != null;
}

/// Starts everything the app needs, and never throws because a backend is
/// missing or unreachable.
Future<UnifyServices> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Demo mode has nothing to be offline from, so its cache stays in memory.
  final TimetableCache cache = UnifyConfig.demo
      ? InMemoryTimetableCache()
      : await HiveTimetableCache.open();

  // Rolls the seven-day reminder window forward for a student who has not
  // opened the app in a while. Not in demo mode, where there is nothing to keep
  // in step and a background task would be a surprise.
  if (!UnifyConfig.demo) {
    await startBackgroundSync();
  }

  if (UnifyConfig.demo || !UnifyConfig.hasSupabase) {
    return UnifyServices(cache: cache);
  }

  try {
    await Supabase.initialize(
      url: UnifyConfig.supabaseUrl,
      // Supabase renamed this key: `anonKey` is deprecated in favour of
      // `publishableKey`. The env var keeps the name readme §10 specifies
      // (SUPABASE_ANON_KEY) because that is what the setup steps tell the owner
      // to paste; it is the same value either way.
      publishableKey: UnifyConfig.supabaseAnonKey,
    );
    final SupabaseClient client = Supabase.instance.client;

    // Every device signs in anonymously, which the user never sees. It is what
    // gives row-level security something to check without asking anyone to
    // make an account.
    if (client.auth.currentSession == null) {
      await client.auth.signInAnonymously();
    }
    return UnifyServices(cache: cache, client: client);
  } on Object {
    // A misconfigured or unreachable backend must not stop the app from
    // starting. It falls back to whatever is cached.
    return UnifyServices(cache: cache);
  }
}
