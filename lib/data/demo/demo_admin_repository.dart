import 'dart:math';

import '../../domain/code.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../admin_repository.dart';
import 'demo_store.dart';

/// The admin panel, running on the demo university.
///
/// Every write lands in the shared [DemoStore], so publishing a timetable or
/// cancelling a lesson here really does change what the student screens show —
/// which is what makes the demo worth trying before any backend exists.
class DemoAdminRepository implements AdminRepository {
  DemoAdminRepository(this._store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DemoStore _store;
  final DateTime Function() _now;
  final Random _random = Random();

  /// Enough delay for a button's busy state to be visible.
  static const Duration _latency = Duration(milliseconds: 180);

  Future<T> _after<T>(T value) => Future<T>.delayed(_latency, () => value);

  @override
  Future<AdminStats> stats() => _after(
    AdminStats(
      courseCount: _store.courses.where((Course c) => !c.archived).length,
      // A believable number: the demo has no real devices to count.
      activeStudents: 34,
      lastPublishedAt: _store.versions.isEmpty
          ? null
          : _store.versions.first.createdAt,
    ),
  );

  @override
  Future<List<Course>> courses() => _after(List<Course>.of(_store.courses));

  @override
  Future<Course> createCourse({
    required String shortName,
    required String title,
    bool hasSubgroups = false,
    String? joinCode,
  }) async {
    final String code = (joinCode == null || joinCode.isEmpty)
        ? UnifyCode.generate(_random)
        : UnifyCode.normalize(joinCode);

    final Course course = Course(
      id: _store.newId('course'),
      shortName: shortName.trim(),
      title: title.trim(),
      joinCode: code,
      hasSubgroups: hasSubgroups,
      studentCount: 0,
      updatedAt: _now(),
    );
    _store.courses = <Course>[..._store.courses, course];
    return _after(course);
  }

  @override
  Future<String> regenerateJoinCode(String courseId) async {
    final String code = UnifyCode.generate(_random);
    _store.courses = _store.courses
        .map(
          (Course c) => c.id == courseId
              ? c.copyWith(joinCode: code, updatedAt: _now())
              : c,
        )
        .toList(growable: false);
    return _after(code);
  }

  @override
  Future<void> archiveCourse(String courseId, {required bool archived}) async {
    _store.courses = _store.courses
        .map(
          (Course c) => c.id == courseId
              ? c.copyWith(archived: archived, updatedAt: _now())
              : c,
        )
        .toList(growable: false);
    return _after(null);
  }

  @override
  Future<TimetableData> timetableFor(String courseId) =>
      _after(_store.timetableFor(courseId));

  @override
  Future<void> upsertLesson(Lesson lesson) async {
    final int index = _store.lessons.indexWhere((Lesson l) => l.id == lesson.id);
    final Lesson saved = lesson.id.isEmpty
        ? lesson.copyWith(id: _store.newId('lesson'))
        : lesson;

    _store.lessons = index >= 0
        ? (List<Lesson>.of(_store.lessons)..[index] = saved)
        : <Lesson>[..._store.lessons, saved];

    _store.touchCourse(saved.courseId);
    return _after(null);
  }

  @override
  Future<void> deleteLesson(String lessonId) async {
    _store.lessons = _store.lessons
        .where((Lesson l) => l.id != lessonId)
        .toList(growable: false);
    // A one-day change pointing at a lesson that no longer exists would be
    // invisible anyway, so it goes too — the same cascade the database does.
    _store.changes = _store.changes
        .where((LessonChange c) => c.lessonId != lessonId)
        .toList(growable: false);
    return _after(null);
  }

  @override
  Future<void> upsertChange(LessonChange change) async {
    final LessonChange saved = change.id.isEmpty
        ? _withId(change, _store.newId('change'))
        : change;
    final int index = _store.changes.indexWhere(
      (LessonChange c) => c.id == saved.id,
    );

    _store.changes = index >= 0
        ? (List<LessonChange>.of(_store.changes)..[index] = saved)
        : <LessonChange>[..._store.changes, saved];

    _store.touchCourse(saved.courseId);
    return _after(null);
  }

  @override
  Future<void> deleteChange(String changeId) async {
    _store.changes = _store.changes
        .where((LessonChange c) => c.id != changeId)
        .toList(growable: false);
    return _after(null);
  }

  @override
  Future<String> publishTimetable({
    required List<String> courseIds,
    required List<Lesson> lessons,
    String? summary,
    bool notify = true,
  }) async {
    // Courses in the file are replaced wholesale; the rest are untouched.
    final List<Lesson> kept = _store.lessons
        .where((Lesson l) => !courseIds.contains(l.courseId))
        .toList();

    final List<Lesson> incoming = lessons
        .map((Lesson l) => l.copyWith(id: _store.newId('lesson')))
        .toList(growable: false);

    _store.lessons = <Lesson>[...kept, ...incoming];

    // Changes that pointed at lessons that no longer exist go with them.
    final Set<String> liveIds = _store.lessons.map((Lesson l) => l.id).toSet();
    _store.changes = _store.changes
        .where(
          (LessonChange c) =>
              c.lessonId == null || liveIds.contains(c.lessonId),
        )
        .toList(growable: false);

    for (final String id in courseIds) {
      _store.touchCourse(id);
    }
    _store.recordVersion(
      summary ?? '${incoming.length} lessons published',
      courseIds,
    );

    return _after(_store.versions.first.id);
  }

  @override
  Future<List<TimetableVersion>> versions() =>
      _after(List<TimetableVersion>.of(_store.versions));

  @override
  Future<void> restoreVersion(String versionId) async {
    // The demo keeps summaries rather than full snapshots, so restoring records
    // the intent without rewriting the week. The Supabase implementation does
    // the real thing, through the same publish path.
    final TimetableVersion version = _store.versions.firstWhere(
      (TimetableVersion v) => v.id == versionId,
      orElse: () => _store.versions.first,
    );
    _store.recordVersion('Restored ${version.summary}', version.courseIds);
    return _after(null);
  }

  @override
  Future<List<Announcement>> announcements() async =>
      List<Announcement>.unmodifiable(_store.announcements);

  @override
  Future<void> updateAnnouncement({
    required String id,
    required String title,
    required String body,
    List<String>? courseIds,
  }) async {
    _store.announcements = <Announcement>[
      for (final Announcement a in _store.announcements)
        if (a.id == id)
          Announcement(
            id: a.id,
            title: title.trim(),
            body: body.trim(),
            courseIds: courseIds,
            createdAt: a.createdAt,
          )
        else
          a,
    ];
  }

  @override
  Future<void> deleteAnnouncement(String id) async {
    _store.announcements = <Announcement>[
      for (final Announcement a in _store.announcements)
        if (a.id != id) a,
    ];
  }

  @override
  Future<void> createAnnouncement({
    required String title,
    required String body,
    List<String>? courseIds,
  }) async {
    _store.announcements = <Announcement>[
      Announcement(
        id: _store.newId('announcement'),
        title: title.trim(),
        body: body.trim(),
        courseIds: courseIds,
        createdAt: _now(),
      ),
      ..._store.announcements,
    ];
    return _after(null);
  }

  @override
  Future<Semester?> currentSemester() => _after(_store.semester);

  @override
  Future<void> upsertSemester(Semester semester) async {
    _store.semester = semester;
    return _after(null);
  }

  @override
  Future<List<Holiday>> holidays() => _after(List<Holiday>.of(_store.holidays));

  @override
  Future<void> upsertHoliday(Holiday holiday) async {
    final Holiday saved = holiday.id.isEmpty
        ? Holiday(
            id: _store.newId('holiday'),
            name: holiday.name,
            startDate: holiday.startDate,
            endDate: holiday.endDate,
            semesterId: holiday.semesterId,
          )
        : holiday;
    final int index = _store.holidays.indexWhere(
      (Holiday h) => h.id == saved.id,
    );

    _store.holidays = index >= 0
        ? (List<Holiday>.of(_store.holidays)..[index] = saved)
        : <Holiday>[..._store.holidays, saved];
    return _after(null);
  }

  @override
  Future<void> deleteHoliday(String holidayId) async {
    _store.holidays = _store.holidays
        .where((Holiday h) => h.id != holidayId)
        .toList(growable: false);
    return _after(null);
  }

  @override
  Future<List<BellPeriod>> bellPeriods() =>
      _after(List<BellPeriod>.of(_store.bellPeriods));

  @override
  Future<void> setBellPeriods(List<BellPeriod> periods) async {
    _store.bellPeriods = List<BellPeriod>.of(periods)
      ..sort((BellPeriod a, BellPeriod b) => a.start.compareTo(b.start));
    return _after(null);
  }

  @override
  Future<void> setAdminCode(String code) async {
    // Nothing to store: the demo's admin code is fixed and documented, and
    // pretending otherwise would let someone lock themselves out of a demo.
    return _after(null);
  }

  @override
  Future<String?> readSetting(String key) => _after(_store.settings[key]);

  @override
  Future<void> writeSetting(String key, String value) async {
    _store.settings[key] = value;
    return _after(null);
  }
}

/// [LessonChange] has no copyWith; only the id ever needs replacing.
LessonChange _withId(LessonChange change, String id) => LessonChange(
  id: id,
  courseId: change.courseId,
  date: change.date,
  kind: change.kind,
  lessonId: change.lessonId,
  newStart: change.newStart,
  newEnd: change.newEnd,
  newSubject: change.newSubject,
  newType: change.newType,
  newRoom: change.newRoom,
  newBuilding: change.newBuilding,
  newTeacher: change.newTeacher,
  subgroup: change.subgroup,
  note: change.note,
  createdAt: change.createdAt,
);
