import '../domain/models.dart';
import '../domain/timetable_data.dart';

/// Everything the admin panel can do.
///
/// Kept apart from [UnifyRepository] on purpose: a student build never touches
/// any of this, and every method here is a write that the database will refuse
/// unless `is_admin()` holds. Two implementations, Supabase and Demo, exactly
/// as readme §10 asks.
abstract interface class AdminRepository {
  Future<AdminStats> stats();

  /// Courses with their join codes and student counts — admin-only data.
  Future<List<Course>> courses();

  Future<Course> createCourse({
    required String shortName,
    required String title,
    bool hasSubgroups,
    String? joinCode,
  });

  /// The old code stops working; students already joined keep their place.
  Future<String> regenerateJoinCode(String courseId);

  Future<void> archiveCourse(String courseId, {required bool archived});

  /// The full timetable of one course, for the editor.
  Future<TimetableData> timetableFor(String courseId);

  Future<void> upsertLesson(Lesson lesson);
  Future<void> deleteLesson(String lessonId);

  Future<void> upsertChange(LessonChange change);
  Future<void> deleteChange(String changeId);

  /// Replaces the named courses' weekly timetables in one transaction and saves
  /// a version. Courses not named are untouched.
  Future<String> publishTimetable({
    required List<String> courseIds,
    required List<Lesson> lessons,
    String? summary,
    bool notify,
  });

  Future<List<TimetableVersion>> versions();
  Future<void> restoreVersion(String versionId);

  /// Every announcement, newest first, for the admin's own list.
  Future<List<Announcement>> announcements();

  Future<void> createAnnouncement({
    required String title,
    required String body,
    List<String>? courseIds,
  });

  /// Corrects one that is already out. A typo used to be permanent: the only
  /// remedy was a second announcement correcting the first, leaving both.
  Future<void> updateAnnouncement({
    required String id,
    required String title,
    required String body,
    List<String>? courseIds,
  });

  /// Withdraws it from every student's feed.
  Future<void> deleteAnnouncement(String id);

  Future<Semester?> currentSemester();
  Future<void> upsertSemester(Semester semester);

  Future<List<Holiday>> holidays();
  Future<void> upsertHoliday(Holiday holiday);
  Future<void> deleteHoliday(String holidayId);

  Future<List<BellPeriod>> bellPeriods();
  Future<void> setBellPeriods(List<BellPeriod> periods);

  /// At least 12 characters. Changing it signs out every other admin device.
  Future<void> setAdminCode(String code);

  Future<String?> readSetting(String key);
  Future<void> writeSetting(String key, String value);
}

/// Keys used with [AdminRepository.readSetting].
abstract final class AdminSettings {
  /// The Google Sheets "publish to web → CSV" link.
  static const String sheetsUrl = 'sheets_csv_url';
}
