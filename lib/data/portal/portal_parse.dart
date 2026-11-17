import 'package:meta/meta.dart';

import '../../domain/app_update.dart';
import '../../domain/attendance_summary.dart';
import '../../domain/course_label.dart';
import '../../domain/local_time.dart';
import '../../domain/models/attendance.dart';
import '../../domain/models/dated_lesson.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/semester.dart';

import 'portal_details_parse.dart';
import 'portal_json.dart';

/// The portal's replies, turned into the app's own shapes.
///
/// Pure functions over decoded JSON, in the data layer and not the domain, so
/// the portal's spelling of a field never reaches a screen — and so every one
/// of them can be tested against a recorded reply with no phone, no network
/// and no widget tree.
///
/// The rule throughout is that one bad row loses one row. A semester must not
/// disappear because a single entry arrived without a start time, which is
/// exactly the sort of thing a university database does in week nine.
abstract final class PortalParse {
  /// `GET /schedule/` — every lesson of the semester, flat, with the register
  /// attached to each one.
  static PortalSchedule schedule(Object? json) {
    if (json is! Map<String, Object?>) {
      return const PortalSchedule(noData: true);
    }

    final List<DatedLesson> lessons = <DatedLesson>[
      for (final Object? row in Json.list(json['entries']))
        if (_lesson(row) case final DatedLesson lesson) lesson,
    ];
    lessons.sort(_byDateThenTime);

    final List<CourseAttendance> summary = <CourseAttendance>[
      for (final Object? row in Json.list(json['attendance_summary']))
        if (_courseAttendance(row) case final CourseAttendance course) course,
    ];

    final ({int? hours, int? limit}) absences =
        PortalDetailsParse.absenceFigures(json);

    return PortalSchedule(
      semester: _semester(json, lessons),
      lessons: List<DatedLesson>.unmodifiable(lessons),
      attendance: List<CourseAttendance>.unmodifiable(
        withDerivedSubjects(summary, lessons),
      ),
      // `no_data` is the portal's own word for "this student has no semester" —
      // a first-year in August, an account with nothing published against it.
      // Different from a call that failed: there is nothing to show, and
      // nothing is wrong.
      noData: Json.boolean(json['no_data']) || lessons.isEmpty,
      // Not sent today. The portal counts lessons, not hours, and states no
      // limit — so Profile counts absences in lessons until these arrive.
      //
      // Read by the same code that reads them off `profile/`, under the same
      // seventeen spellings and the same nested shapes, rather than the three
      // names this parser used to know. A stated limit may arrive *either*
      // on `profile/` or at the top of this reply, so the two
      // have to be equally good at finding it — otherwise the portal could
      // answer the request in the documented way and the app would still show
      // the university's general figure.
      absenceHours: absences.hours,
      absenceLimit: absences.limit,
      // What the portal says about the app itself, when it says anything.
      release: _release(json),
    );
  }

  /// What the portal publishes about the app, or [AppRelease.none].
  ///
  /// Nothing sends this today — it is the shape to ask the portal team for,
  /// and until one of them adds it every launch reads an empty block and the
  /// app says nothing about versions. Put on `schedule/` on purpose: it is the
  /// call that goes out when a student signs in and every time they refresh,
  /// which is exactly when a floor needs to arrive.
  ///
  /// ```json
  /// "app": {
  ///   "minimum": "1.3.0",
  ///   "latest": "1.4.0",
  ///   "message": "The register moved. Older versions read it wrong.",
  ///   "android_url": "<the Play listing>",
  ///   "ios_url": "<the App Store listing>"
  /// }
  /// ```
  ///
  /// The two links are written as placeholders rather than as real addresses
  /// on purpose. `privacy_claims_test.dart` reads every URL in `lib/` and
  /// holds the app to the policy's promise that `portal.dii.tj` is the only
  /// host it ever talks to — and the test is deliberately too blunt to tell a
  /// comment from code, which is the right trade: a store address spelled out
  /// here would have to be waved through, and the next one after it would be a
  /// real connection nobody noticed. Unify never holds these addresses; the
  /// portal sends them, the phone opens them.
  ///
  /// Read under every spelling the field might arrive under, like everything
  /// else here, and from the top of the reply as `min_app_version` /
  /// `latest_app_version` for a portal that would rather not nest it. The
  /// top-level names are deliberately the prefixed ones: a bare `minimum` at
  /// the root of a timetable reply could mean anything.
  static AppRelease _release(Map<String, Object?> json) {
    final Map<String, Object?> block = _firstMap(json, <String>[
      'app',
      'app_version',
      'mobile_app',
      'client',
    ]);
    final Map<String, Object?> stores = _firstMap(block, <String>[
      'urls',
      'links',
      'store',
      'stores',
    ]);

    String? read(List<String> nested, List<String> root) =>
        Json.first(block, nested) ??
        Json.first(stores, nested) ??
        Json.first(json, root);

    return AppRelease(
      minimum: read(
        <String>[
          'minimum',
          'min',
          'min_version',
          'minimum_version',
          'min_supported',
          'required',
        ],
        <String>['min_app_version', 'minimum_app_version', 'app_min_version'],
      ),
      latest: read(
        <String>['latest', 'current', 'newest', 'version', 'latest_version'],
        <String>['latest_app_version', 'app_latest_version'],
      ),
      message: read(
        <String>['message', 'note', 'reason', 'detail'],
        <String>['app_message'],
      ),
      androidUrl: read(
        <String>['android_url', 'android', 'play_url', 'play'],
        <String>['app_android_url'],
      ),
      iosUrl: read(
        <String>['ios_url', 'ios', 'app_store_url', 'appstore'],
        <String>['app_ios_url'],
      ),
    );
  }

  /// The first of [keys] that holds an object. `Json.map` on its own cannot do
  /// this: it takes one value, and the field has four plausible names.
  static Map<String, Object?> _firstMap(
    Map<String, Object?> source,
    List<String> keys,
  ) {
    for (final String key in keys) {
      final Object? value = source[key];
      if (value is Map<String, Object?>) {
        return value;
      }
    }
    return const <String, Object?>{};
  }

  /// The sign-in reply. Tolerant about what the token field is called, because
  /// `token`, `access` and `access_token` are all conventional and only one of
  /// them is right.
  static String? token(Object? json) {
    final Map<String, Object?> source = Json.map(json);
    final String? direct = Json.first(source, <String>[
      'token',
      'access',
      'access_token',
      'auth_token',
      'key',
      'jwt',
    ]);
    if (direct != null) {
      return direct;
    }
    // Some APIs wrap it: {"data": {"token": ...}}.
    for (final String key in <String>['data', 'result', 'auth']) {
      final Object? nested = source[key];
      if (nested is Map<String, Object?>) {
        final String? value = token(nested);
        if (value != null) {
          return value;
        }
      }
    }
    return null;
  }

  /// The portal's `lesson_type_code`, in the app's vocabulary.
  ///
  /// Both the code and the short label are checked, and Cyrillic as well as
  /// Latin, because the portal is bilingual: a timetable typed by hand ends up
  /// in whichever language the person typing it was using.
  static LessonType lessonType(String? code, String? label) {
    final String text = _vocabulary(code, label);
    if (_matches(text, <String>[
      'exam',
      'final',
      'midterm',
      'экзам',
      'зачет',
      'зачёт',
      'имтих',
    ])) {
      return LessonType.exam;
    }
    if (_matches(text, <String>['lab', 'лаб'])) {
      return LessonType.lab;
    }
    if (_matches(text, <String>['semin', 'семин'])) {
      return LessonType.seminar;
    }
    if (_matches(text, <String>['pract', 'практ', 'recit', 'pr'])) {
      return LessonType.practice;
    }
    if (_matches(text, <String>['theor', 'lect', 'лекц', 'теор', 'th'])) {
      return LessonType.lecture;
    }
    return LessonType.other;
  }

  // --- one lesson ----------------------------------------------------------

  static DatedLesson? _lesson(Object? row) {
    if (row is! Map<String, Object?>) {
      return null;
    }
    final DateTime? date = Json.date(row['date']);
    final LocalTime? start = Json.time(row['start_time']);
    if (date == null || start == null) {
      return null;
    }

    final ({String? code, String name}) course = CourseLabel.parse(
      Json.string(row['course']) ?? '',
    );
    final String? code = Json.string(row['lesson_type_code']);
    final String? label = Json.string(row['lesson_type']);

    return DatedLesson(
      date: date,
      start: start,
      // Without an end time a lesson would be over before it began. The
      // university's periods are 50 minutes, which is a better guess than zero.
      end: Json.time(row['end_time']) ?? start.plusMinutes(50),
      subject: course.name,
      courseCode: course.code,
      type: lessonType(code, label),
      typeLabel: label,
      room: Json.string(row['room']),
      teacher: Json.string(row['teacher']),
      isShared: Json.boolean(row['is_locked']),
      isRecitation: _isRecitation(row, code, label),
      attendance: _mark(row['attendance']),
    );
  }

  /// Whether attending is optional.
  ///
  /// `is_recitation` arrived on the schedule call on 17 November 2026, and it
  /// is the answer wherever the portal sends it: it is the registry's own
  /// flag, and it is the only thing that can tell the two apart. The label
  /// cannot — the portal writes `Pr` / `practice` for a recitation and for a
  /// compulsory practical alike, so every recitation not spelled out as one
  /// read as compulsory, and a student was told to turn up to a class nobody
  /// was taking a register at.
  ///
  /// The label is still read when the field is absent, which is what an older
  /// deployment of the portal sends. Dropping that reading would trade the
  /// recitations the app already recognises for the ones it does not.
  static bool _isRecitation(
    Map<String, Object?> row,
    String? code,
    String? label,
  ) =>
      Json.flag(row['is_recitation']) ??
      _matches(_vocabulary(code, label), <String>['recit', 'консульт']);

  static AttendanceMark? _mark(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    return AttendanceMark(
      status: AttendanceStatus.parse(raw['status']),
      note: Json.string(raw['note']),
    );
  }

  // --- the semester of attendance ------------------------------------------

  static CourseAttendance? _courseAttendance(Object? row) {
    if (row is! Map<String, Object?>) {
      return null;
    }
    final String? raw = Json.first(row, <String>['course_name', 'course']);
    if (raw == null) {
      return null;
    }
    final ({String? code, String name}) course = CourseLabel.parse(raw);
    return CourseAttendance(
      courseCode: course.code,
      courseName: course.name,
      present: Json.integer(row['present']),
      absent: Json.integer(row['absent']),
      late: Json.integer(row['late']),
      excused: Json.integer(row['excused']),
      notMarked: Json.integer(row['not_marked']),
      total: Json.integer(row['total']),
      // `fromPortal` defaults to true, which is what every row parsed here is:
      // the portal's own, and what Profile's figure is summed from. The rows
      // counted off the timetable say so for themselves — see
      // `summariseAttendance`.
    );
  }

  // --- the semester itself -------------------------------------------------

  /// What the app anchors its week numbers to.
  ///
  /// `date_range` is the portal's own answer and is used when it gives one;
  /// otherwise the first and last lesson are as good a definition of a semester
  /// as exists.
  static Semester? _semester(
    Map<String, Object?> json,
    List<DatedLesson> lessons,
  ) {
    final Map<String, Object?> range = Json.map(json['date_range']);
    DateTime? first = Json.date(range['first']);
    DateTime? last = Json.date(range['last']);
    if (lessons.isNotEmpty) {
      first ??= lessons.first.date;
      last ??= lessons.last.date;
    }
    if (first == null || last == null || last.isBefore(first)) {
      return null;
    }

    final String id = Json.string(json['active_semester_id']) ?? 'current';
    return Semester(
      id: id,
      // Never shown. The portal does not name its semesters, and inventing
      // "Autumn 2026" would be the app telling a student something it does not
      // know. What Today shows is the week number, which comes from the dates.
      name: 'Semester $id',
      startDate: first,
      endDate: last,
    );
  }

  // --- small shared pieces -------------------------------------------------

  static String _vocabulary(String? code, String? label) =>
      '${code ?? ''} ${label ?? ''}'.toLowerCase();

  static bool _matches(String text, List<String> needles) =>
      needles.any(text.contains);

  static int _byDateThenTime(DatedLesson a, DatedLesson b) {
    final int byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.start.compareTo(b.start);
  }
}

/// What `GET /schedule/` came back with.
@immutable
final class PortalSchedule {
  const PortalSchedule({
    this.semester,
    this.lessons = const <DatedLesson>[],
    this.attendance = const <CourseAttendance>[],
    this.noData = false,
    this.absenceHours,
    this.absenceLimit,
    this.release = AppRelease.none,
  });

  final Semester? semester;
  final List<DatedLesson> lessons;
  final List<CourseAttendance> attendance;

  /// The portal has nothing for this student yet. Not an error.
  final bool noData;

  /// Absence hours used, and the limit. Both null until the portal sends them.
  final int? absenceHours;
  final int? absenceLimit;

  /// What the portal says about the app itself. [AppRelease.none] until one of
  /// them publishes anything, which is where things stand.
  final AppRelease release;
}
