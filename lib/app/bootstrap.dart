import 'package:flutter/widgets.dart';

import '../data/cache/timetable_cache.dart';
import '../data/portal/portal_api.dart';
import '../data/portal/portal_client.dart';
import '../data/portal/portal_credentials.dart';
import '../services/background/background_sync.dart';
import 'config.dart';

/// The things that have to exist before the first frame.
@immutable
class UnifyServices {
  const UnifyServices({
    required this.cache,
    required this.credentials,
    this.api,
  });

  final TimetableCache cache;

  /// Where the portal session is kept. In demo mode this is in memory, so
  /// nothing is written to the keystore by an app that is only pretending.
  final PortalCredentials credentials;

  /// Null in demo mode, and null when no portal key is configured — in which
  /// case the app still runs, on demo data. Readme §9: Unify must work fully
  /// without a backend.
  final PortalApi? api;

  bool get hasPortal => api != null;
}

/// Starts everything the app needs, and never throws because the portal is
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

  if (UnifyConfig.demo || !UnifyConfig.hasPortal) {
    return UnifyServices(
      cache: cache,
      credentials: InMemoryPortalCredentials(),
    );
  }

  return UnifyServices(
    cache: cache,
    credentials: KeystorePortalCredentials(),
    api: PortalApi(PortalClient()),
  );
}
