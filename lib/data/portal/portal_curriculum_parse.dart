import '../../domain/models/grades.dart';
import 'portal_json.dart';

/// `GET curriculum/` — the whole study plan, semester by semester.
///
/// Where `grades/` is the mark book for what is being taught now, this is the
/// transcript: every course of the degree, the letter grade for anything
/// finished, and the GPA points behind it.
///
/// ```jsonc
/// {
///   "turn": 1,
///   "speciality": "Computer science (2026)",
///   "semesters": [{
///     "semester_num": 1,
///     "courses": [{
///       "code": "CS 105", "name": "Information technology",
///       "credits": 4.0, "control_type": "exam",
///       "grade": "IP",            // a letter once finished; null for pass/fail
///       "numeric_score": null,    // set only when finished
///       "preview_score": 25,      // the running score while in progress
///       "display_score": 25,      // the one to show
///       "gpa_points": null,       // null while in progress
///       "is_passing": null
///     }]
///   }]
/// }
/// ```
///
/// `display_score` is the portal's own helper — numeric when finished,
/// preview while not — and is read in preference to working it out again
/// here. The fallback exists for a reply that omits it.
abstract final class PortalCurriculumParse {
  static StudyPlan parse(Object? json) {
    final Map<String, Object?> root = Json.map(json);

    final Object? raw = root.containsKey('semesters')
        ? root['semesters']
        : (json is List<Object?> ? json : null);

    final List<PlanSemester> semesters = <PlanSemester>[
      for (final Object? row in Json.list(raw))
        if (row is Map<String, Object?>) _semester(row),
    ];

    // No reply has carried a GPA yet. Read anyway, under the names a
    // registry would plausibly use, so that the day one appears the app
    // shows the university's own figure instead of its own arithmetic.
    final Map<String, Object?> block = Json.map(root['gpa']);
    return StudyPlan(
      turn: root.containsKey('turn') ? Json.integer(root['turn']) : null,
      speciality: Json.string(root['speciality']) ?? '',
      semesters: List<PlanSemester>.unmodifiable(semesters),
      portalGpa:
          Json.number(root, <String>['gpa', 'cumulative_gpa', 'total_gpa']) ??
          Json.number(block, <String>['cumulative', 'total', 'value']),
      portalGpaScale:
          Json.number(root, <String>['gpa_scale']) ??
          Json.number(block, <String>['scale']),
    );
  }

  static PlanSemester _semester(Map<String, Object?> row) => PlanSemester(
    number: Json.integer(row['semester_num']),
    courses: List<PlannedCourse>.unmodifiable(<PlannedCourse>[
      for (final Object? course in Json.list(row['courses']))
        if (course is Map<String, Object?>) _course(course),
    ]),
  );

  static PlannedCourse _course(Map<String, Object?> row) {
    final int? numeric = _int(row['numeric_score']);
    final int? preview = _int(row['preview_score']);

    return PlannedCourse(
      code: Json.string(row['code']) ?? '',
      name: Json.string(row['name']) ?? '',
      credits: Json.decimal(row['credits']) ?? 0,
      controlType: Json.string(row['control_type']) ?? '',
      // Null rather than empty: a pass/fail course has no grade at all, and
      // `''` would be a grade the screen then has to test for separately.
      grade: Json.string(row['grade']),
      numericScore: numeric,
      previewScore: preview,
      displayScore: _int(row['display_score']) ?? numeric ?? preview,
      gpaPoints: Json.decimal(row['gpa_points']),
      isPassing: Json.flag(row['is_passing']),
    );
  }

  /// `Json.integer` answers 0 for null, which here would turn "not graded"
  /// into "scored nothing".
  static int? _int(Object? raw) => Json.decimal(raw)?.round();
}
