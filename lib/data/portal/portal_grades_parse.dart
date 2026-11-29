import '../../domain/course_label.dart';
import '../../domain/models/grades.dart';
import 'portal_json.dart';

/// `GET grades/` — the mark book, one semester at a time.
///
/// This file used to be written to a shape the app *asked* the portal team
/// for: `{"gpa": …, "courses": […]}`. What they built is different, and the
/// difference is not cosmetic — marks arrive per semester, components arrive
/// as a flat post-order list, and the running total arrives as a string like
/// `IP (25)`. The old parser looked for `courses` at the root, found
/// `semesters` instead, and read a live reply as an empty one.
///
/// So this is written to the reply the portal actually sends, verified
/// against a real account:
///
/// ```jsonc
/// {
///   "semesters": [{
///     "semester_id": 17,
///     "semester_name": "2026-2027 · 1",
///     "is_active": true,
///     "courses": [{
///       "course_name": "CS 105 — Information technology",
///       "teacher": "…", "section": "…", "control_type": "exam",
///       "total_credits": 4.0,
///       "final": "IP (25)",            // null for a pass/fail course
///       "nodes": [ … flat, post-order … ]
///     }]
///   }]
/// }
/// ```
///
/// A 404 is read as [GradeBook.unavailable] rather than as an empty mark
/// book, so the screen can say "not available" instead of showing a student
/// a blank list of their own marks.
abstract final class PortalGradesParse {
  static GradeBook parse(Object? json) {
    final Map<String, Object?> root = Json.map(json);

    // A bare list of semesters is accepted as well. It costs one line and it
    // means a reply that drops the wrapper still reads.
    final Object? raw = root.containsKey('semesters')
        ? root['semesters']
        : (json is List<Object?> ? json : null);

    final List<GradeSemester> semesters = <GradeSemester>[
      for (final Object? row in Json.list(raw))
        if (row is Map<String, Object?>) _semester(row),
    ];

    return GradeBook(semesters: List<GradeSemester>.unmodifiable(semesters));
  }

  /// `2026-2027 · 1` -> year 2026, half 1.
  ///
  /// Lenient about the separator, which is a middle dot on this portal and
  /// could be anything on the next: four digits at the front, a 1 or a 2 at
  /// the end, and whatever the registry likes in between.
  static final RegExp _nameParts = RegExp(r'^\s*(\d{4}).*?([12])\s*$');

  static GradeSemester _semester(Map<String, Object?> row) {
    final String name = Json.string(row['semester_name']) ?? '';
    final RegExpMatch? parts = _nameParts.firstMatch(name);

    return GradeSemester(
      id: Json.integer(row['semester_id']),
      name: name,
      academicYear: parts == null ? null : int.tryParse(parts.group(1)!),
      half: parts == null ? null : int.tryParse(parts.group(2)!),
      isActive: Json.boolean(row['is_active']),
      courses: List<GradeCourse>.unmodifiable(<GradeCourse>[
        for (final Object? course in Json.list(row['courses']))
          if (course is Map<String, Object?>) _course(course),
      ]),
    );
  }

  static GradeCourse _course(Map<String, Object?> row) {
    final String raw = Json.string(row['course_name']) ?? '';
    final ({String? code, String name}) label = CourseLabel.parse(raw);

    final List<GradeNode> flat = <GradeNode>[
      for (final Object? node in Json.list(row['nodes']))
        if (node is Map<String, Object?>) _node(node),
    ];

    return GradeCourse(
      code: label.code,
      title: label.name,
      teacher: Json.string(row['teacher']) ?? '',
      section: Json.string(row['section']) ?? '',
      controlType: Json.string(row['control_type']) ?? '',
      credits: Json.decimal(row['total_credits']) ?? 0,
      // `final` is null on a pass/fail course, and null is the answer the
      // screen needs — not an empty string it would then have to re-test.
      finalRaw: Json.string(row['final']),
      components: GradeNode.tree(flat),
    );
  }

  static GradeNode _node(Map<String, Object?> row) {
    // `score` arrives as a decimal *string* — "99.00" — and `score_pct` as an
    // int. Both are null until the component is marked.
    final double? score = Json.decimal(row['score']);
    final double? pct = Json.decimal(row['score_pct']);

    return GradeNode(
      name: Json.string(row['name']) ?? '',
      maxScore: Json.decimal(row['max_score']) ?? 0,
      percent: Json.decimal(row['percent']) ?? 0,
      depth: Json.integer(row['depth_level']),
      isMultiple: Json.boolean(row['is_multiple']),
      // Absent means a leaf: a node with no children is the common case, and
      // reading a missing flag as "computed" would hand it children it has
      // not got.
      isLeaf: row.containsKey('is_leaf') ? Json.boolean(row['is_leaf']) : true,
      isComputed: Json.boolean(row['is_computed']),
      isAdminRoot: Json.boolean(row['is_admin_root']),
      gradedOn: Json.date(row['grade_date']),
      score: score,
      scorePct: pct?.round(),
    );
  }
}
