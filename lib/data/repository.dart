import 'package:meta/meta.dart';

import '../domain/models.dart';
import '../domain/timetable_data.dart';
import 'cache/timetable_codec.dart';

/// What typing a code produced.
@immutable
sealed class RedeemResult {
  const RedeemResult();
}

/// A course code matched. The student is now a member.
final class JoinedCourse extends RedeemResult {
  const JoinedCourse(this.course);
  final Course course;
}

/// The admin code matched. Admin mode is on until it is switched off.
final class UnlockedAdmin extends RedeemResult {
  const UnlockedAdmin();
}

/// Nothing matched. Readme §11 is deliberate about this: the server returns one
/// generic error, so a wrong course code and a wrong admin code are
/// indistinguishable and the admin path stays invisible.
final class CodeRejected extends RedeemResult {
  const CodeRejected({this.rateLimited = false});

  /// Too many tries. The message changes; nothing else does.
  final bool rateLimited;
}

/// Everything the app reads and writes.
///
/// There are two implementations — Supabase and Demo — and the app only ever
/// talks to this interface, so demo mode is not a special case anywhere above
/// `lib/data/`.
abstract interface class UnifyRepository {
  /// Normalises and checks a typed code.
  /// Checks a typed code.
  ///
  /// [deviceHash] and [deviceModel] let the server count one phone once, however
  /// many times it leaves, reinstalls and rejoins. Both may be null — the
  /// platform may decline to say — and the server then falls back to counting
  /// per install, exactly as it did before.
  Future<RedeemResult> redeemCode(
    String code, {
    String? deviceHash,
    String? deviceModel,
  });

  /// The course this device belongs to, or null if it hasn't joined one.
  Future<Course?> course(String courseId);

  /// Everything needed to resolve any date for [courseId].
  Future<TimetableData> timetable(String courseId);

  /// What is already on this device, without touching the network.
  ///
  /// Readme §10 asks the app to render from cache immediately and sync behind
  /// it. [course] and [timetable] could not do that: both went to the server
  /// first and fell back to the cache only when it failed, so an online
  /// relaunch sat on a spinner for a round trip while a perfectly good copy of
  /// yesterday's timetable lay on disk.
  ///
  /// Null when this device has never synced this course — a first join, where
  /// waiting is the only honest thing to do.
  Future<CachedTimetable?> cached(String courseId);

  /// Announcements and timetable changes, newest first.
  Future<List<UpdateItem>> updates(String courseId);

  /// Stops this device receiving anything further for the course.
  Future<void> leaveCourse(String courseId);

  /// Whether the server still considers this device an admin.
  ///
  /// Readme §6.1 promises that changing the admin code signs out every other
  /// admin device. Deleting the row did that server-side, but the device kept
  /// its own stored flag and never asked again — so a revoked admin went on
  /// seeing the panel while every write inside it failed. Nothing but asking
  /// can tell them.
  ///
  /// Returns null when the question could not be answered — offline, or the
  /// request failed. Only a definite `false` may revoke admin mode locally: an
  /// admin on a train must not be signed out by a lost connection.
  Future<bool?> isStillAdmin();

  /// Gives up admin on the server, not just on this device.
  ///
  /// "Exit admin mode" used to flip a stored flag and stop there, so the panel
  /// disappeared while the row granting it stayed. The schema was always built
  /// for this — `admins_delete_own` exists precisely so a device can stand
  /// itself down — the app simply never asked.
  ///
  /// Never throws: exiting is the user's decision and must work offline. The
  /// row is then left behind, which costs nothing, because admin mode is not
  /// restored from the server.
  Future<void> giveUpAdmin();

  /// Marks this device as still here.
  ///
  /// Feeds "students in the last 30 days" on the admin dashboard. Without it
  /// `last_seen_at` never moves off `joined_at`, so the number answers "who
  /// joined recently" and falls to zero after a month of daily use. Stores
  /// nothing about who the student is — that is the whole point of it being a
  /// timestamp on an anonymous row.
  Future<void> touchMembership();

  /// When the data last came from the server, or null if it never has.
  ///
  /// Readme §10: the app renders from cache immediately and syncs behind it, so
  /// a student needs to be told quietly when what they are looking at is old.
  DateTime? get lastSyncedAt;

  /// True when the most recent attempt to reach the server failed and the data
  /// being served is the cached copy.
  bool get isOffline;
}
