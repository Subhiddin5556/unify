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
/// * **Opening the app** syncs only if what is on the phone is older than
///   [freshFor]. Below that the cache is simply shown — it is the same
///   semester, and the app says how old it is.
/// * **Coming back to the app** needs [resumeFreshFor], which is far longer,
///   because resuming is not a decision. Opening the app is something a
///   student does a few times a day; switching away to a chat and back is
///   something they do a few times a lecture, and it is where the flood came
///   from.
/// * **A pull-to-refresh** always syncs, because the student is standing there
///   asking for it, but not twice inside [pullFloor]: pulling three times in a
///   row is impatience, not new information. **This is the path that is always
///   available** — every screen pulls — and it is deliberately the only one
///   with no long floor under it, so a student who wants to know *now* never
///   has to wait out a window.
/// * **A portal that could not answer** is left alone for [firstBackoff],
///   doubling up to [maxBackoff], so a portal having a bad afternoon is not
///   held under by the same phones that noticed. A `Retry-After` header wins
///   over all of it.
/// * **A call the portal does not have** — `grades/`, `updates/` — is asked
///   for again at most once every [probeMissingEvery], instead of twice on
///   every single launch.
///
/// Nothing here is a timer: the app never wakes up to poll. These are floors
/// under things the student themselves set off, with one exception, and it is
/// written down rather than left to be discovered.
///
/// **The background task fetches `grades/`.** Every six hours, so that a mark
/// landing on a Saturday reaches a student who has not opened the app since
/// Friday — which is the entire point of telling them at all. It is two small
/// replies, it is the only scheduled request the app makes, and it is not
/// budgeted here: a floor under it would be a floor under the one thing this
/// app has that is genuinely news. Nothing else in the background touches the
/// network; the reminders are re-planned from the cache.
abstract final class SyncPolicy {
  /// How long a synced semester counts as current when the app is opened.
  ///
  /// An hour. Opening the app is a decision — a student wants to know what is
  /// next — so it is worth one request, but only one: opening it five times
  /// between two lectures is the same question five times, and the second to
  /// fifth answers would be identical.
  ///
  /// It was fifteen minutes, which is about a third of a lesson, and that was
  /// chosen when every resume also went out. With resumes on their own floor
  /// (see [resumeFreshFor]) and a pull-to-refresh on every screen, an hour
  /// costs a student nothing they cannot get in one gesture, and costs the
  /// portal a few requests a day per phone instead of a few dozen.
  static const Duration freshFor = Duration(hours: 1);

  /// And how long when the app merely comes back to the foreground.
  ///
  /// Six hours, which in practice means a resume does not reach the portal at
  /// all. Switching to a chat and back is not a student asking for anything,
  /// and it is the single most common thing that happens to this app: one
  /// lecture of it used to be a dozen whole semesters down the wire. Multiply
  /// by an intake and that alone is most of the traffic.
  ///
  /// Longer than [freshFor] on purpose, so the two can never contradict each
  /// other: anything a resume considers stale, an open does too.
  static const Duration resumeFreshFor = Duration(hours: 6);

  /// The shortest gap between two pulls that both reach the portal.
  ///
  /// The one short number here, and it stays short: a pull is the student
  /// saying "now", and the app's answer to every other wait above is "pull if
  /// you want it sooner".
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
  /// `grades/` and `updates/` do not exist yet and answering them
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
