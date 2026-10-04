import '../../domain/academic_period.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import 'demo_data.dart';

/// The demo university's mutable state.
///
/// [DemoData] describes a believable week; this holds the copy the app actually
/// edits. Both the student repository and the admin one read and write the same
/// instance, so publishing a change in the admin panel really does change what
/// the student screens show — which is the only way the demo is worth having.
///
/// Everything is seeded relative to the moment it is first built, so Now and
/// Next are always visible.
class DemoStore {
  DemoStore({DateTime Function()? now}) : _now = now ?? DateTime.now {
    _seed();
  }

  final DateTime Function() _now;

  late Semester semester;
  late List<Course> courses;
  late List<Holiday> holidays;
  late List<AcademicPeriod> periods;
  late List<BellPeriod> bellPeriods;
  late List<Lesson> lessons;
  late List<LessonChange> changes;
  late List<Announcement> announcements;
  late List<TimetableVersion> versions;

  final Map<String, String> settings = <String, String>{};

  /// Counts up so generated ids stay unique and readable in a debugger.
  int _nextId = 1;

  String newId(String prefix) => '$prefix-${_nextId++}';

  void _seed() {
    final DateTime at = _now();
    semester = DemoData.semester(at);
    courses = <Course>[DemoData.course(at)];
    holidays = DemoData.holidays(at);
    periods = DemoData.periods(at);
    bellPeriods = List<BellPeriod>.of(DemoData.bells);
    lessons = DemoData.lessons();
    changes = DemoData.changes(at);
    announcements = DemoData.announcements(at);
    versions = <TimetableVersion>[
      TimetableVersion(
        id: 'version-seed',
        createdAt: at.subtract(const Duration(days: 2)),
        summary: '${lessons.length} lessons published',
        courseIds: <String>[DemoData.courseId],
        courseNames: <String>['CS-2A'],
      ),
    ];
  }

  Course? courseById(String id) {
    for (final Course course in courses) {
      if (course.id == id) {
        return course;
      }
    }
    return null;
  }

  /// Everything needed to resolve any date for [courseId].
  TimetableData timetableFor(String courseId) => TimetableData(
    semester: semester,
    holidays: holidays,
    periods: periods,
    bellPeriods: bellPeriods,
    lessons: lessons
        .where((Lesson l) => l.courseId == courseId)
        .toList(growable: false),
    changes: changes
        .where((LessonChange c) => c.courseId == courseId)
        .toList(growable: false),
    announcements: announcements
        .where(
          (Announcement a) =>
              a.courseIds == null || a.courseIds!.contains(courseId),
        )
        .toList(growable: false),
  );

  /// Records a version, newest first.
  void recordVersion(String summary, List<String> courseIds) {
    versions = <TimetableVersion>[
      TimetableVersion(
        id: newId('version'),
        createdAt: _now(),
        summary: summary,
        courseIds: courseIds,
        courseNames: courseIds
            .map((String id) => courseById(id)?.shortName ?? id)
            .toList(growable: false),
      ),
      ...versions,
    ];
  }

  /// Marks a course as touched, which is what the dashboard's "last published"
  /// and the student app's sync both key off.
  void touchCourse(String courseId) {
    courses = courses
        .map(
          (Course c) => c.id == courseId ? c.copyWith(updatedAt: _now()) : c,
        )
        .toList(growable: false);
  }
}
