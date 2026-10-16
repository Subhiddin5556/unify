import 'package:flutter/widgets.dart';

import '../data/cache/timetable_cache.dart';
import '../data/photo_cache.dart';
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
    required this.photos,
    this.api,
  });

  final TimetableCache cache;

  /// Where the student's photo is kept. In memory in demo mode, which has none.
  final PhotoCache photos;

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

  // A debug build fails loudly here rather than showing "Unify can't reach the
  // portal right now" from the sign-in screen. PORTAL_API_KEY has no default,
  // so a plain `flutter run` sends an empty X-API-Key header and every call
  // comes back 403 — which looks exactly like a broken login and is not one.
  //
  // Asserts are stripped from a release build, where there is nothing a student
  // could do about it anyway and the quiet message is the right answer.
  assert(
    UnifyConfig.portalApiKey.isNotEmpty,
    'portalApiKey is empty — launch with ./build.sh run, not plain flutter run',
  );

  final TimetableCache cache = await HiveTimetableCache.open();

  // Rolls the seven-day reminder window forward for a student who has not
  // opened the app in a while.
  await startBackgroundSync();

  return UnifyServices(
    cache: cache,
    credentials: KeystorePortalCredentials(),
    photos: FilePhotoCache(),
    api: UnifyConfig.hasPortal ? PortalApi(PortalClient()) : null,
  );
}
