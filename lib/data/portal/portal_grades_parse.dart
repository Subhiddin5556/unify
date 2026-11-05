import '../../domain/course_label.dart';
import '../../domain/models/grades.dart';
import 'portal_json.dart';

/// `GET grades/`, to the shape this side asked the portal team for.
///
/// **No such endpoint exists yet.** This is written to the contract the app
/// published rather than to a guess — an earlier version of this file *was* a
/// guess, accepting three speculative shapes, and was deleted for it. The
/// difference is that the shape below has been sent to the portal team as the
/// thing being asked for:
///
/// ```json
/// {
///   "gpa": {"current": 3.72, "cumulative": 3.65, "scale": 4.0},
///   "courses": [
///     {
///       "course": "SS 201 — Culturology",
///       "total": 78, "max": 100, "letter": "B+",
///       "grades": [{"title": "Midterm", "score": 36, "max": 40, "weight": 40}]
///     }
///   ]
/// }
/// ```
///
/// A bare list of courses works too, as does a flat list of marks each naming
/// its own course, because a registry that already stores marks one per row
/// should not have to reshape them for us. Every field but the course name is
/// optional, and a 404 is read as [Grades.unavailable] so the card says "Not
/// available yet" rather than showing a student an empty list of their marks.
abstract final class PortalGradesParse {
  static Grades parse(Object? json) {
    final Map<String, Object?> root = Json.map(json);
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[
      for (final Object? row in Json.list(_courses(json)))
        if (row is Map<String, Object?>) row,
    ];

    final bool nested = rows.any(
      (Map<String, Object?> row) => _entryList(row) != null,
    );
    final List<CourseGrades> courses = nested
        ? <CourseGrades>[
            for (final Map<String, Object?> row in rows) _course(row),
          ]
        : _grouped(rows);

    courses.sort(
      (CourseGrades a, CourseGrades b) => a.label.compareTo(b.label),
    );

    return Grades(
      courses: List<CourseGrades>.unmodifiable(courses),
      gpa: _gpa(root),
    );
  }

  /// The GPA block, or whatever of it the portal publishes.
  static Gpa _gpa(Map<String, Object?> root) {
    final Map<String, Object?> block = Json.map(root['gpa']);
    // Also read at the top level, in case it is sent flat.
    final Map<String, Object?> source = block.isEmpty ? root : block;

    return Gpa(
      current: Json.number(source, <String>[
        'current',
        'semester',
        'current_gpa',
        'semester_gpa',
        'gpa',
      ]),
      cumulative: Json.number(source, <String>[
        'cumulative',
        'overall',
        'total',
        'cumulative_gpa',
      ]),
      scale: Json.number(source, <String>['scale', 'max', 'out_of']),
    );
  }

  static Object? _courses(Object? json) {
    if (json is Map<String, Object?>) {
      for (final String key in <String>[
        'courses',
        'results',
        'grades',
        'subjects',
        'items',
        'data',
      ]) {
        final Object? nested = json[key];
        if (nested is List<Object?>) {
          return nested;
        }
      }
    }
    return json;
  }

  static List<Object?>? _entryList(Map<String, Object?> row) {
    for (final String key in <String>[
      'grades',
      'marks',
      'items',
      'entries',
      'components',
      'scores',
      'assessments',
    ]) {
      final Object? value = row[key];
      if (value is List<Object?>) {
        return value;
      }
    }
    return null;
  }

  /// One subject with its marks inside it.
  static CourseGrades _course(Map<String, Object?> row) {
    final ({String? code, String name}) course = CourseLabel.parse(
      Json.first(row, _courseKeys) ?? '',
    );
    final ({double? score, String? letter}) total = _scoreOrLetter(
      row,
      <String>['total', 'total_score', 'final', 'final_score', 'score', 'mark'],
    );
    return CourseGrades(
      courseCode: course.code,
      courseName: course.name,
      entries: List<GradeEntry>.unmodifiable(<GradeEntry>[
        for (final Object? entry in _entryList(row) ?? const <Object?>[])
          if (entry is Map<String, Object?>) _entry(entry),
      ]),
      score: total.score,
      max: Json.number(row, _maxKeys),
      letter: total.letter ?? Json.first(row, _letterKeys),
    );
  }

  /// A flat list of marks, gathered under the subject each one names.
  static List<CourseGrades> _grouped(List<Map<String, Object?>> rows) {
    final Map<String, List<Map<String, Object?>>> bySubject =
        <String, List<Map<String, Object?>>>{};
    for (final Map<String, Object?> row in rows) {
      final String subject = Json.first(row, _courseKeys) ?? '';
      bySubject.putIfAbsent(subject, () => <Map<String, Object?>>[]).add(row);
    }

    return <CourseGrades>[
      for (final MapEntry<String, List<Map<String, Object?>>> group
          in bySubject.entries)
        _subject(group.key, group.value),
    ];
  }

  static CourseGrades _subject(
    String rawName,
    List<Map<String, Object?>> rows,
  ) {
    final ({String? code, String name}) course = CourseLabel.parse(rawName);
    final List<GradeEntry> entries = rows.map(_entry).toList(growable: false);

    // One mark with nothing to call it is the subject's own grade, not a
    // subject with one anonymous piece of work in it — which is the shape a
    // registry publishing a single final mark per subject produces.
    if (entries.length == 1 && entries.single.title.isEmpty) {
      final GradeEntry only = entries.single;
      return CourseGrades(
        courseCode: course.code,
        courseName: course.name,
        score: only.score,
        max: only.max,
        letter: only.letter,
      );
    }

    return CourseGrades(
      courseCode: course.code,
      courseName: course.name,
      entries: List<GradeEntry>.unmodifiable(entries),
    );
  }

  static GradeEntry _entry(Map<String, Object?> row) {
    final ({double? score, String? letter}) value = _scoreOrLetter(
      row,
      <String>['score', 'mark', 'grade', 'points', 'value', 'result'],
    );
    return GradeEntry(
      title:
          Json.first(row, <String>[
            'title',
            'name',
            'assessment',
            'component',
            'label',
            'type',
            'exam_type',
          ]) ??
          '',
      score: value.score,
      max: Json.number(row, _maxKeys),
      weight: _weight(row),
      letter: value.letter ?? Json.first(row, _letterKeys),
      date: Json.date(row['date'] ?? row['graded_at'] ?? row['created_at']),
    );
  }

  /// `grade` is a number in some systems and a letter in others, so whichever
  /// arrives lands in the right field instead of being coerced into a number
  /// and lost.
  static ({double? score, String? letter}) _scoreOrLetter(
    Map<String, Object?> row,
    List<String> keys,
  ) {
    for (final String key in keys) {
      final Object? raw = row[key];
      if (raw == null) {
        continue;
      }
      final double? parsed = Json.decimal(raw);
      if (parsed != null) {
        return (score: parsed, letter: null);
      }
      final String? text = Json.string(raw);
      if (text != null) {
        return (score: null, letter: text);
      }
    }
    return (score: null, letter: null);
  }

  /// A weight reported as `40` and one reported as `0.4` mean the same thing,
  /// and both are sent by systems that offer a choice.
  static double? _weight(Map<String, Object?> row) {
    final double? raw = Json.number(row, <String>[
      'weight',
      'weight_pct',
      'percent',
      'share',
    ]);
    if (raw == null) {
      return null;
    }
    return raw > 1 ? raw / 100 : raw;
  }

  static const List<String> _courseKeys = <String>[
    'course',
    'course_name',
    'subject',
    'subject_name',
    'discipline',
    'name',
  ];

  static const List<String> _maxKeys = <String>[
    'max',
    'max_score',
    'out_of',
    'max_points',
  ];

  static const List<String> _letterKeys = <String>[
    'letter',
    'letter_grade',
    'grade_letter',
  ];
}
