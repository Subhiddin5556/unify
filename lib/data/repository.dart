import 'package:meta/meta.dart';

import '../domain/models.dart';
import '../domain/timetable_data.dart';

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
  Future<RedeemResult> redeemCode(String code);

  /// The course this device belongs to, or null if it hasn't joined one.
  Future<Course?> course(String courseId);

  /// Everything needed to resolve any date for [courseId].
  Future<TimetableData> timetable(String courseId);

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

  /// When the data last came from the server, or null if it never has.
  ///
  /// Readme §10: the app renders from cache immediately and syncs behind it, so
  /// a student needs to be told quietly when what they are looking at is old.
  DateTime? get lastSyncedAt;

  /// True when the most recent attempt to reach the server failed and the data
  /// being served is the cached copy.
  bool get isOffline;
}
