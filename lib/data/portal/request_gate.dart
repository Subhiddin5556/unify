import '../sync_policy.dart';
import 'portal_client.dart';

/// What the app is allowed to ask the portal for, and when.
///
/// Pulled out of the repository because it is a different kind of thing: no
/// network, no storage, no portal vocabulary — a small state machine over a
/// clock, which is exactly the sort of logic that is easy to get wrong and
/// easy to test once it stands on its own.
///
/// It answers one question — may this go out? — and remembers two facts to
/// answer it with: when the last sync worked, and how long the portal has
/// asked, or earned, to be left alone. The numbers it reads are all in
/// [SyncPolicy]; none of them live here.
class RequestGate {
  // Positional, because Dart forbids a named parameter starting with an
  // underscore and the clock is private — the same reason PortalRepository
  // takes its collaborators positionally.
  RequestGate(this._now);

  final DateTime Function() _now;

  DateTime? _lastSyncedAt;

  /// When a request last *went out*, whether or not it worked.
  ///
  /// Separate from [_lastSyncedAt], which only moves when the portal answers.
  /// The pull floor has to be measured from this one: measured from the last
  /// success, it does not exist at all for a portal that is failing — which is
  /// the one moment it matters, because that is when every phone that noticed
  /// is pulling at a server that is already struggling.
  DateTime? _lastTriedAt;

  bool _isOffline = false;
  DateTime? _quietUntil;
  Duration? _backoff;

  /// When data last came from the portal, or null if it never has.
  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// True when the last attempt failed and what is being served is the cache.
  bool get isOffline => _isOffline;

  /// What the cache knows, on a cold start.
  ///
  /// Taken only if nothing better is known: a semester read off the disk is
  /// evidence of when the portal last answered, and it is what stops a
  /// relaunch two minutes after a sync from asking all over again.
  void rememberCached(DateTime? syncedAt) {
    _lastSyncedAt ??= syncedAt;
    // And it counts as an attempt, so a relaunch two seconds after a sync
    // cannot pull its way straight back out to the portal.
    _lastTriedAt ??= syncedAt;
  }

  /// Whether a sync now would be asking the portal for what it just said.
  ///
  /// Resuming the app is not news: a student who switches to a chat and back
  /// four times in a lecture used to send four whole semesters down the wire.
  /// A pull-to-refresh is news — somebody is standing there asking — so it
  /// clears every gate but the few seconds that separate one pull from the
  /// next, and reaches a portal that is in its backoff window too.
  bool tooSoon({required bool force}) {
    final DateTime at = _now();
    // Absolute throughout, so a phone whose clock jumped backwards syncs
    // rather than going quiet until the clock catches up.
    if (force) {
      // The last attempt, not the last answer. A pull clears the backoff
      // window — somebody is standing there watching "Offline" and is allowed
      // to try — but not the few seconds between one pull and the next, and
      // against a portal that is refusing fast those are the only thing
      // between a student's thumb and a request every time it lands.
      final DateTime? tried = _lastTriedAt;
      return tried != null && at.difference(tried).abs() < SyncPolicy.pullFloor;
    }
    final DateTime? last = _lastSyncedAt;
    if (last != null && at.difference(last).abs() < SyncPolicy.freshFor) {
      return true;
    }
    final DateTime? quiet = _quietUntil;
    return quiet != null && at.isBefore(quiet);
  }

  /// The portal answered. Whatever it was last asked to be left alone about
  /// is over.
  void succeeded(DateTime at) {
    _lastSyncedAt = at;
    _lastTriedAt = at;
    _isOffline = false;
    _quietUntil = null;
    _backoff = null;
  }

  /// It could not answer, so it is left alone for a while.
  ///
  /// A portal having a bad afternoon must not be held under by every phone
  /// that noticed. Its own `Retry-After` beats any interval this app could
  /// pick for *this* wait; failing that the wait doubles, up to
  /// [SyncPolicy.maxBackoff].
  ///
  /// **The ladder is only ever seeded by the app's own numbers.** It used to
  /// be set to whatever the portal asked for, which quietly switched the
  /// backoff off for the rest of the session the first time a server said
  /// `Retry-After: 0` — a legal answer, and one some proxies give. Zero went
  /// into [SyncPolicy.backoffAfter], which doubles it, and zero doubled is
  /// zero: every failure after that was answered with no wait at all, from
  /// every phone that got the header, at a portal already having a bad
  /// afternoon. The header governs one response; how many times in a row this
  /// has failed is the app's own count, and only success resets it.
  void failed(PortalFailure failure) {
    _isOffline = true;
    _lastTriedAt = _now();
    final Duration? asked = failure is PortalUnavailable
        ? failure.retryAfter
        : null;
    final Duration ladder = SyncPolicy.backoffAfter(_backoff);
    _backoff = ladder;
    _quietUntil = _now().add(asked ?? ladder);
  }

  /// Signing out: nothing here is true of the next student.
  void reset() {
    _lastSyncedAt = null;
    _lastTriedAt = null;
    _isOffline = false;
    _quietUntil = null;
    _backoff = null;
  }
}
