import '../../domain/course_label.dart';
import '../../domain/models/grades.dart';
import 'portal_json.dart';

/// `GET /grades/`, whichever shape it turns out to have.
///
/// The exact reply is not recorded yet — api.md documents the schedule call and
/// says the marks are there to be fetched. Rather than guess once and be wrong,
/// this accepts the three shapes it realistically is:
///
/// 1. one object per subject, with its marks nested under `grades` / `marks` /
///    `items`;
/// 2. a flat list of marks, each naming its subject, which are gathered here;
/// 3. either of those wrapped in `results` or `data`, as a paginated API does.
///
/// Whichever it is, the screen above does not change, and the test alongside
/// this file records all three so the day the real reply arrives it is one
/// case to confirm rather than a parser to write.
abstract final class PortalGradesParse {
  static List<CourseGrades> parse(Object? json) {
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[
      for (final Object? row in Json.list(_unwrap(json)))
        if (row is Map<String, Object?>) row,
    ];
    if (rows.isEmpty) {
      return const <CourseGrades>[];
    }

    final bool nested = rows.any(
      (Map<String, Object?> row) => _entryList(row) != null,
    );
    final List<CourseGrades> courses = nested
        ? <CourseGrades>[
            for (final Map<String, Object?> row in rows) _course(row),
          ]
        : _grouped(rows);

    courses.sort((CourseGrades a, CourseGrades b) => a.label.compareTo(b.label));
    return List<CourseGrades>.unmodifiable(courses);
  }

  static Object? _unwrap(Object? json) {
    if (json is Map<String, Object?>) {
      for (final String key in <String>[
        'results',
        'grades',
        'courses',
        'data',
        'items',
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
    // subject with one anonymous piece of work in it. This is the shape a
    // portal uses when it publishes a single final mark per subject, and
    // listing it as an unnamed row under its own heading would read as a bug.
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

  /// A weight reported as `40` and a weight reported as `0.4` mean the same
  /// thing, and both are sent by systems that offer a choice.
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
