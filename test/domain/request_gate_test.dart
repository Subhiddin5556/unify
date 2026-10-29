import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_client.dart';
import 'package:unify/data/portal/request_gate.dart';
import 'package:unify/data/sync_policy.dart';

/// The gate on its own, away from the portal it guards.
///
/// `request_budget_test.dart` counts what actually goes out over a mock
/// portal, which is the test that matters; this one covers the corners that
/// are awkward to reach from there — a clock that moves backwards, and a
/// portal that says how long to wait.
void main() {
  late DateTime now;
  late RequestGate gate;

  setUp(() {
    now = DateTime(2026, 10, 28, 9);
    gate = RequestGate(() => now);
  });

  test('nothing known yet is never too soon', () {
    expect(gate.tooSoon(force: false), isFalse);
    expect(gate.lastSyncedAt, isNull);
    expect(gate.isOffline, isFalse);
  });

  test('a fresh sync closes it, and time opens it again', () {
    gate.succeeded(now);
    expect(gate.tooSoon(force: false), isTrue);

    now = now.add(SyncPolicy.freshFor - const Duration(minutes: 1));
    expect(gate.tooSoon(force: false), isTrue);

    now = now.add(const Duration(minutes: 2));
    expect(gate.tooSoon(force: false), isFalse);
  });

  test('a pull gets through what a resume does not', () {
    gate.succeeded(now);
    now = now.add(const Duration(minutes: 1));

    expect(gate.tooSoon(force: false), isTrue);
    expect(gate.tooSoon(force: true), isFalse);
  });

  test('the three windows stay in the order that makes them coherent', () {
    // A pull is the student saying "now", so it has the only short floor.
    // Opening the app is a decision and is worth a request an hour. Resuming
    // is not a decision at all — it happens a few times a lecture — so it is
    // held to the longest window, and `reminder_sync.dart` checks that one
    // before it asks for anything.
    //
    // The order is what keeps the three from contradicting each other: a
    // resume that considers the cache stale is looking at something an open
    // would call stale too, so the gate can never turn away a sync the resume
    // handler has already decided to make.
    expect(
      SyncPolicy.pullFloor,
      lessThan(SyncPolicy.freshFor),
      reason: 'a pull must never be held back by the window an open obeys',
    );
    expect(
      SyncPolicy.freshFor,
      lessThan(SyncPolicy.resumeFreshFor),
      reason: 'a resume asks for less than an open, never more',
    );
  });

  test('but not two pulls in the same breath', () {
    gate.succeeded(now);
    now = now.add(SyncPolicy.pullFloor - const Duration(seconds: 1));

    expect(gate.tooSoon(force: true), isTrue);
  });

  test('a clock that jumps backwards does not lock the app out', () {
    // A phone that corrects its time, or a student who sets it by hand. A
    // signed difference would read as "synced two hours in the future" and
    // hold the gate shut until the clock caught up.
    gate.succeeded(now);
    now = now.subtract(const Duration(hours: 5));

    expect(gate.tooSoon(force: false), isFalse);
  });

  test('a failure quietens it, and doubles the wait each time', () {
    gate.failed(const PortalUnavailable(detail: 'down'));
    expect(gate.isOffline, isTrue);
    expect(gate.tooSoon(force: false), isTrue);

    now = now.add(SyncPolicy.firstBackoff);
    expect(gate.tooSoon(force: false), isFalse);

    // Second failure: twice as long.
    gate.failed(const PortalUnavailable(detail: 'still down'));
    now = now.add(SyncPolicy.firstBackoff);
    expect(
      gate.tooSoon(force: false),
      isTrue,
      reason: 'one more first-backoff is not enough the second time',
    );
    now = now.add(SyncPolicy.firstBackoff);
    expect(gate.tooSoon(force: false), isFalse);
  });

  test("the portal's own Retry-After beats the app's guess", () {
    gate.failed(
      const PortalUnavailable(
        detail: 'rate limited',
        retryAfter: Duration(minutes: 10),
      ),
    );

    now = now.add(const Duration(minutes: 5));
    expect(gate.tooSoon(force: false), isTrue);

    now = now.add(const Duration(minutes: 6));
    expect(gate.tooSoon(force: false), isFalse);
  });

  test('a pull reaches a portal that is being left alone', () {
    gate.failed(const PortalUnavailable(detail: 'down'));

    expect(
      gate.tooSoon(force: true),
      isFalse,
      reason: 'a student watching "Offline" is allowed to try',
    );
  });

  test('success clears the backoff, so the next failure starts over', () {
    gate.failed(const PortalUnavailable(detail: 'down'));
    gate.failed(const PortalUnavailable(detail: 'down'));
    gate.succeeded(now);
    expect(gate.isOffline, isFalse);

    // Past the freshness window first, or that is what closes the gate and
    // the backoff never gets a say.
    now = now.add(SyncPolicy.freshFor + const Duration(minutes: 1));
    gate.failed(const PortalUnavailable(detail: 'down'));
    now = now.add(SyncPolicy.firstBackoff);
    expect(
      gate.tooSoon(force: false),
      isFalse,
      reason: 'the wait is back to the first one, not where it left off',
    );
  });

  test('a cached semester counts as knowing when the portal last answered', () {
    gate.rememberCached(now.subtract(const Duration(minutes: 2)));
    expect(gate.tooSoon(force: false), isTrue);

    // And it never overwrites something better.
    gate.succeeded(now);
    gate.rememberCached(now.subtract(const Duration(days: 1)));
    expect(gate.lastSyncedAt, now);
  });

  test('signing out forgets all of it', () {
    gate.succeeded(now);
    gate.failed(const PortalUnavailable(detail: 'down'));
    gate.reset();

    expect(gate.lastSyncedAt, isNull);
    expect(gate.isOffline, isFalse);
    expect(gate.tooSoon(force: false), isFalse);
  });
}
