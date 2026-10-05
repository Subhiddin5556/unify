import '../../domain/code.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../cache/timetable_codec.dart';
import '../repository.dart';
import 'demo_data.dart';
import 'demo_store.dart';

/// An in-memory repository. No Supabase, no Firebase, no network.
///
/// Selected by `--dart-define=UNIFY_DEMO=true`. Readme §10: the demo data is
/// generated relative to the current date, so Now and Next are always visible
/// whenever the app is opened.
class DemoRepository implements UnifyRepository {
  DemoRepository({DateTime Function()? now, DemoStore? store})
    : _now = now ?? DateTime.now,
      _store = store ?? DemoStore(now: now);

  final DateTime Function() _now;

  /// Shared with the admin repository, so an edit made in the admin panel really
  /// does change what the student screens show.
  final DemoStore _store;

  /// Mirrors the server's rate limit so the demo shows the same message.
  int _failedAttempts = 0;
  static const int _maxAttempts = 5;

  /// Just enough delay for the button's busy state to be visible, so the demo
  /// feels like the real thing rather than instant.
  static const Duration _latency = Duration(milliseconds: 220);

  @override
  Future<RedeemResult> redeemCode(
    String code, {
    String? deviceHash,
    String? deviceModel,
  }) async {
    await Future<void>.delayed(_latency);
    final String normalized = UnifyCode.normalize(code);

    if (normalized == DemoData.studentCode) {
      _failedAttempts = 0;
      return JoinedCourse(
        _store.courseById(DemoData.courseId) ?? DemoData.course(_now()),
      );
    }
    if (normalized == DemoData.adminCode) {
      _failedAttempts = 0;
      return const UnlockedAdmin();
    }

    _failedAttempts++;
    // One generic rejection either way, so a wrong admin code and a wrong
    // course code look identical.
    return CodeRejected(rateLimited: _failedAttempts > _maxAttempts);
  }

  @override
  Future<Course?> course(String courseId) async => _store.courseById(courseId);

  @override
  Future<TimetableData> timetable(String courseId) async =>
      _store.timetableFor(courseId);

  @override
  Future<List<UpdateItem>> updates(String courseId) async {
    final TimetableData data = _store.timetableFor(courseId);
    return buildUpdates(
      announcements: data.announcements,
      changes: data.changes,
      lessons: data.lessons,
    );
  }

  @override
  Future<bool?> isStillAdmin() async =>
      // Demo mode has no server to disagree with.
      null;

  @override
  Future<CachedTimetable?> cached(String courseId) async =>
      // Demo data is generated in memory and never costs a round trip, so
      // there is nothing to warm up from.
      null;

  @override
  Future<void> giveUpAdmin() async {}

  @override
  Future<void> touchMembership() async {}

  @override
  Future<void> leaveCourse(String courseId) async {
    _failedAttempts = 0;
  }

  // Demo mode has no server, so it is never stale and never offline.
  @override
  DateTime? get lastSyncedAt => _now();

  @override
  bool get isOffline => false;
}

/// Folds announcements and timetable changes into one feed, newest first.
///
/// Readme §6.2: Updates shows both in one list. Keeping the fold here means the
/// Supabase repository and the demo one produce identically shaped feeds.
List<UpdateItem> buildUpdates({
  required List<Announcement> announcements,
  required List<LessonChange> changes,
  required List<Lesson> lessons,
}) {
  final Map<String, Lesson> byId = <String, Lesson>{
    for (final Lesson lesson in lessons) lesson.id: lesson,
  };

  final List<UpdateItem> items = <UpdateItem>[
    for (final Announcement a in announcements)
      UpdateItem(
        id: 'announcement-${a.id}',
        kind: UpdateKind.announcement,
        title: a.title,
        body: a.body,
        createdAt: a.createdAt,
      ),
    for (final LessonChange c in changes)
      UpdateItem(
        id: 'change-${c.id}',
        kind: UpdateKind.timetableChange,
        title: _changeTitle(c, byId[c.lessonId]),
        body: c.note ?? '',
        createdAt: c.createdAt,
        date: c.date,
        courseId: c.courseId,
      ),
  ]..sort(
    (UpdateItem a, UpdateItem b) => b.createdAt.compareTo(a.createdAt),
  );

  return List<UpdateItem>.unmodifiable(items);
}

/// A one-line summary of a change.
///
/// Deliberately not localised here: the feed's titles are generated from data
/// rather than from a fixed string table, and the subject names they quote are
/// the admin's own words. Phase 5 formats push messages the same way.
String _changeTitle(LessonChange change, Lesson? lesson) {
  final String subject =
      change.newSubject ?? lesson?.subject ?? 'A class';
  return switch (change.kind) {
    ChangeKind.cancelled => 'Cancelled: $subject',
    ChangeKind.extra => 'Extra class: $subject',
    ChangeKind.modified => switch (change) {
      LessonChange(newRoom: final String room?) => 'Room changed: $subject → $room',
      LessonChange(newStart: final LocalTime start?) =>
        'Time changed: $subject → ${start.format()}',
      LessonChange(newTeacher: final String teacher?) =>
        'Teacher changed: $subject → $teacher',
      _ => 'Changed: $subject',
    },
  };
}
