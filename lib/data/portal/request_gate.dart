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
  void rememberCached(DateTime? syncedAt) => _lastSyncedAt ??= syncedAt;

  /// Whether a sync now would be asking the portal for what it just said.
  ///
  /// Resuming the app is not news: a student who switches to a chat and back
  /// four times in a lecture used to send four whole semesters down the wire.
  /// A pull-to-refresh is news — somebody is standing there asking — so it
  /// clears every gate but the few seconds that separate one pull from the
  /// next, and reaches a portal that is in its backoff window too.
  bool tooSoon({required bool force}) {
    final DateTime at = _now();
    final DateTime? last = _lastSyncedAt;
    final Duration floor = force ? SyncPolicy.pullFloor : SyncPolicy.freshFor;
    // Absolute, so a phone whose clock jumped backwards syncs rather than
    // going quiet until the clock catches up.
    if (last != null && at.difference(last).abs() < floor) {
      return true;
    }
    if (force) {
      return false;
    }
    final DateTime? quiet = _quietUntil;
    return quiet != null && at.isBefore(quiet);
  }

  /// The portal answered. Whatever it was last asked to be left alone about
  /// is over.
  void succeeded(DateTime at) {
    _lastSyncedAt = at;
    _isOffline = false;
    _quietUntil = null;
    _backoff = null;
  }

  /// It could not answer, so it is left alone for a while.
  ///
  /// A portal having a bad afternoon must not be held under by every phone
  /// that noticed. Its own `Retry-After` beats any interval this app could
  /// pick; failing that the wait doubles, up to [SyncPolicy.maxBackoff].
  void failed(PortalFailure failure) {
    _isOffline = true;
    final Duration? asked = failure is PortalUnavailable
        ? failure.retryAfter
        : null;
    final Duration wait = asked ?? SyncPolicy.backoffAfter(_backoff);
    _backoff = wait;
    _quietUntil = _now().add(wait);
  }

  /// Signing out: nothing here is true of the next student.
  void reset() {
    _lastSyncedAt = null;
    _isOffline = false;
    _quietUntil = null;
    _backoff = null;
  }
}
