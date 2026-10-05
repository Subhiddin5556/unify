import 'package:unify/data/cache/timetable_codec.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';

/// A repository that returns exactly what a test hands it.
///
/// The demo data generates itself relative to "now", which is perfect for the
/// app and awkward for a test that wants to pin a specific holiday or an empty
/// day. This takes the data as given.
class FakeRepository implements UnifyRepository {
  FakeRepository({
    required this.course_,
    required this.data,
    this.feed = const <UpdateItem>[],
    this.stillAdmin,
  });

  final Course course_;
  final TimetableData data;
  final List<UpdateItem> feed;

  /// What the server would say to `is_admin()`. Null means "cannot tell".
  final bool? stillAdmin;

  /// What the last redeem was told about this phone.
  String? lastDeviceHash;
  String? lastDeviceModel;

  @override
  Future<RedeemResult> redeemCode(
    String code, {
    String? deviceHash,
    String? deviceModel,
  }) async {
    lastDeviceHash = deviceHash;
    lastDeviceModel = deviceModel;
    return const CodeRejected();
  }

  @override
  Future<Course?> course(String courseId) async => course_;

  @override
  Future<TimetableData> timetable(String courseId) async => data;

  @override
  Future<List<UpdateItem>> updates(String courseId) async => feed;

  @override
  Future<bool?> isStillAdmin() async => stillAdmin;

  /// Set by [giveUpAdmin], so a test can prove the server was told.
  bool gaveUpAdmin = false;
  int touches = 0;

  /// What a relaunch would find on disk. Null means a cold first join.
  CachedTimetable? warm;

  @override
  Future<CachedTimetable?> cached(String courseId) async => warm;

  @override
  Future<void> giveUpAdmin() async => gaveUpAdmin = true;

  @override
  Future<void> touchMembership() async => touches++;

  @override
  Future<void> leaveCourse(String courseId) async {}

  @override
  DateTime? get lastSyncedAt => DateTime(2026, 10, 5, 9);

  @override
  bool get isOffline => false;
}
