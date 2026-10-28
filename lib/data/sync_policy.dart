/// How often Unify is allowed to ask the portal for anything.
///
/// One student's phone is not the problem; several thousand of them are. The
/// app used to re-fetch the whole semester every time it came back to the
/// foreground, so a student who switches to WhatsApp and back twenty times in
/// a lecture sent twenty `GET schedule/` requests — each one the whole
/// semester, each one almost certainly identical to the last. Multiply that by
/// an intake and the portal is answering tens of thousands of pointless calls
/// a day.
///
/// So every request the app makes is now budgeted here, in one place, in plain
/// numbers that can be reasoned about without reading the repository:
///
/// * **Opening or resuming the app** syncs only if what is on the phone is
///   older than [freshFor]. Below that the cache is simply shown — it is the
///   same semester, and the app says how old it is.
/// * **A pull-to-refresh** always syncs, because the student is standing there
///   asking for it, but not twice inside [pullFloor]: pulling three times in a
///   row is impatience, not new information.
/// * **A portal that could not answer** is left alone for [firstBackoff],
///   doubling up to [maxBackoff], so a portal having a bad afternoon is not
///   held under by the same phones that noticed. A `Retry-After` header wins
///   over all of it.
/// * **A call the portal does not have** — `grades/`, `updates/` — is asked
///   for again at most once every [probeMissingEvery], instead of twice on
///   every single launch.
///
/// Nothing here is a timer: the app never wakes up to poll. These are floors
/// under things the student themselves set off. The background task does not
/// touch the network at all.
abstract final class SyncPolicy {
  /// How long a synced semester counts as current.
  ///
  /// Fifteen minutes is about a third of a lesson: long enough that flicking
  /// in and out of the app costs nothing, short enough that a room change
  /// published during a break is on screen before the next bell.
  static const Duration freshFor = Duration(minutes: 15);

  /// The shortest gap between two pulls that both reach the portal.
  static const Duration pullFloor = Duration(seconds: 15);

  /// How long the student's own details count as current.
  ///
  /// `GET profile/` carries a name, a speciality, a year and the absence
  /// hours. The first three change once a semester at most and the fourth
  /// changes when a teacher fills in a register — so it is asked for a few
  /// times a day rather than beside every schedule, which keeps the ordinary
  /// sync at exactly one request.
  static const Duration detailsFreshFor = Duration(hours: 2);

  /// How long the portal is left alone after it failed to answer once.
  static const Duration firstBackoff = Duration(minutes: 1);

  /// And at most, however many times it fails.
  static const Duration maxBackoff = Duration(minutes: 30);

  /// How often a call that answered 404 is tried again.
  ///
  /// `grades/` and `updates/` do not exist yet (`docs/portal-api.md`) and answering them
  /// costs the portal a request each per launch for every student in the
  /// university. A day is short enough that the morning after the portal team
  /// ships one, every phone has found it.
  static const Duration probeMissingEvery = Duration(hours: 24);

  /// The next wait after [previous] did not work, capped at [maxBackoff].
  static Duration backoffAfter(Duration? previous) {
    if (previous == null) {
      return firstBackoff;
    }
    final Duration doubled = previous * 2;
    return doubled > maxBackoff ? maxBackoff : doubled;
  }
}
