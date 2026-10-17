import 'package:meta/meta.dart';

import '../../domain/attendance_summary.dart';
import '../../domain/course_label.dart';
import '../../domain/local_time.dart';
import '../../domain/models/attendance.dart';
import '../../domain/models/dated_lesson.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/semester.dart';
import '../../domain/models/student.dart';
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

    return PortalSchedule(
      semester: _semester(json, lessons),
      lessons: List<DatedLesson>.unmodifiable(lessons),
      attendance: List<CourseAttendance>.unmodifiable(
        _withDerivedSubjects(summary, lessons),
      ),
      // `no_data` is the portal's own word for "this student has no semester" —
      // a first-year in August, an account with nothing published against it.
      // Different from a call that failed: there is nothing to show, and
      // nothing is wrong.
      noData: Json.boolean(json['no_data']) || lessons.isEmpty,
      // Not sent today. The portal counts lessons, not hours, and states no
      // limit — so Profile counts absences in lessons until these arrive.
      absenceHours: _count(json, <String>[
        'absence_hours',
        'absences_hours',
        'missed_hours',
      ]),
      absenceLimit: _count(json, <String>[
        'absence_limit',
        'absence_hours_limit',
        'max_absence_hours',
      ]),
    );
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

  /// Who signed in. [username] is what they typed, and stands in whenever the
  /// portal says nothing about them at all.
  static StudentProfile profile(Object? json, {required String username}) {
    final Map<String, Object?> source = _profileObject(json);
    return StudentProfile(
      username:
          Json.first(source, <String>['username', 'login', 'student_code']) ??
          username,
      name: Json.first(source, <String>[
        'full_name',
        'name',
        'student_name',
        'fio',
        'display_name',
      ]),
      group: Json.first(source, <String>[
        'group',
        'group_name',
        'student_group',
        'class',
      ]),
      programme: Json.first(source, <String>[
        'major',
        'programme',
        'program',
        'speciality',
        'specialty',
        'faculty',
        'department',
        'direction',
      ]),
      specialityCode: Json.first(source, <String>[
        'speciality_code',
        'specialty_code',
        'programme_code',
        'major_code',
        'code',
      ]),
      isActive: source.containsKey('is_active') || source.containsKey('active')
          ? Json.boolean(source['is_active'] ?? source['active'])
          : null,
      // Not sent by the portal today. Read anyway, under every name it might
      // arrive under, so adding it upstream needs no change here.
      year: Json.first(source, <String>[
        'year',
        'study_year',
        'course',
        'course_number',
        'grade',
      ]),
      studentId: Json.first(source, <String>[
        'student_id',
        'student_number',
        'record_book',
        'id',
      ]),
    );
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

  /// An integer the portal may not have sent at all, as opposed to one it sent
  /// as zero — which is why this is not [Json.integer].
  static int? _count(Map<String, Object?> json, List<String> keys) {
    for (final String key in keys) {
      final Object? raw = json[key];
      if (raw is num) {
        return raw.round();
      }
      if (raw is String && int.tryParse(raw.trim()) != null) {
        return int.parse(raw.trim());
      }
    }
    return null;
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
      isRecitation: _matches(_vocabulary(code, label), <String>[
        'recit',
        'консульт',
      ]),
      attendance: _mark(row['attendance']),
    );
  }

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
    );
  }

  /// A subject that is on the timetable but missing from the summary still has
  /// to appear on the Courses screen, so its counts are worked out from the
  /// lessons themselves. The portal's own summary wins wherever it exists — it
  /// can see lessons outside the window the app was given.
  static List<CourseAttendance> _withDerivedSubjects(
    List<CourseAttendance> summary,
    List<DatedLesson> lessons,
  ) {
    final Set<String> known = summary
        .map((CourseAttendance c) => c.label)
        .toSet();
    return <CourseAttendance>[
      ...summary,
      for (final CourseAttendance derived in summariseAttendance(lessons))
        if (!known.contains(derived.label)) derived,
    ];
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

  static Map<String, Object?> _profileObject(Object? json) {
    final Map<String, Object?> source = Json.map(json);
    for (final String key in <String>['student', 'profile', 'user', 'data']) {
      final Object? nested = source[key];
      if (nested is Map<String, Object?>) {
        return nested;
      }
    }
    return source;
  }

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
  });

  final Semester? semester;
  final List<DatedLesson> lessons;
  final List<CourseAttendance> attendance;

  /// The portal has nothing for this student yet. Not an error.
  final bool noData;

  /// Absence hours used, and the limit. Both null until the portal sends them.
  final int? absenceHours;
  final int? absenceLimit;
}
