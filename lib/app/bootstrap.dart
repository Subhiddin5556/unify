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
    required this.api,
    this.signedInAtLaunch = false,
  });

  final TimetableCache cache;

  /// Where the student's photo is kept, between launches.
  final PhotoCache photos;

  /// Where the portal session is kept: the Android keystore, and nothing else.
  final PortalCredentials credentials;

  /// The portal. Built even when no API key was passed in — every call then
  /// fails the way an unreachable portal does, which is what the sign-in
  /// screen already knows how to say.
  final PortalApi api;

  /// Whether the keystore already held a session when the app started.
  ///
  /// `sessionProvider` is the authority on this and stays so — but it answers
  /// asynchronously, and for the frame or two before it does there is no
  /// verdict at all. The router used to let that frame through, which meant a
  /// student who was not signed in got the timetable for a moment and then
  /// the sign-in screen: the app looked like it had let them in and changed
  /// its mind.
  ///
  /// So the same question is asked once here, where the native splash is
  /// still covering the screen, and the router reads this until the provider
  /// has a real answer. False if the read failed: sign-in is the screen that
  /// knows how to recover, and the provider will correct it either way.
  final bool signedInAtLaunch;
}

/// Starts everything the app needs, and never throws.
///
/// Not because the portal is missing or unreachable, and not because the
/// keystore or the cache will not open either: every one of those has a
/// degraded answer, and a launch that fails has none.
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

  // Never allowed to stop the app starting. `HiveTimetableCache.open` already
  // throws away a box it cannot open and makes a new one; this is for the
  // phone where even that fails — no storage, or none this app may write to.
  // An in-memory cache means the timetable is fetched on every launch and
  // nothing is readable offline, which is a worse app and is still an app.
  TimetableCache cache;
  try {
    cache = await HiveTimetableCache.open();
  } on Object {
    cache = InMemoryTimetableCache();
  }

  // Before the first frame, not during it. See [UnifyServices.signedInAtLaunch].
  final PortalCredentials credentials = KeystorePortalCredentials();
  bool signedInAtLaunch;
  try {
    signedInAtLaunch = await credentials.read() != null;
  } on Object {
    signedInAtLaunch = false;
  }

  // Rolls the seven-day reminder window forward for a student who has not
  // opened the app in a while.
  await startBackgroundSync();

  return UnifyServices(
    cache: cache,
    credentials: credentials,
    photos: FilePhotoCache(),
    api: PortalApi(PortalClient()),
    signedInAtLaunch: signedInAtLaunch,
  );
}
