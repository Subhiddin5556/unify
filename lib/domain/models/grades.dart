import 'package:meta/meta.dart';

/// One mark: a midterm, a lab, a final, whatever the subject is assessed by.
@immutable
final class GradeEntry {
  const GradeEntry({
    required this.title,
    this.score,
    this.max,
    this.weight,
    this.letter,
    this.date,
  });

  /// What it was for — `Midterm`, `Lab 3`, `Final`.
  final String title;

  /// Null for a piece of work that has been set but not marked, which is a
  /// state worth showing rather than hiding.
  final double? score;

  /// What it was out of. Null when the portal reports marks on a scale it
  /// doesn't state, in which case nothing is turned into a percentage.
  final double? max;

  /// Its share of the subject, 0–1, when the portal says.
  final double? weight;

  /// `A`, `B+`, `зачёт` — shown as sent.
  final String? letter;

  final DateTime? date;

  bool get isMarked => score != null || (letter ?? '').isNotEmpty;

  /// 0–1, or null when there is no scale to divide by.
  double? get fraction =>
      (score != null && max != null && max! > 0) ? score! / max! : null;

  @override
  bool operator ==(Object other) =>
      other is GradeEntry &&
      other.title == title &&
      other.score == score &&
      other.max == max &&
      other.weight == weight &&
      other.letter == letter &&
      other.date == date;

  @override
  int get hashCode => Object.hash(title, score, max, weight, letter, date);

  @override
  String toString() => 'GradeEntry($title, $score/$max)';
}

/// One subject's marks for the semester.
@immutable
final class CourseGrades {
  const CourseGrades({
    required this.courseCode,
    required this.courseName,
    this.entries = const <GradeEntry>[],
    this.score,
    this.max,
    this.letter,
  });

  /// `SS 201`, or null when the portal gave only a name.
  final String? courseCode;
  final String courseName;

  /// Newest last, as a semester reads.
  final List<GradeEntry> entries;

  /// The subject's own total, when the portal reports one. Not summed from
  /// [entries]: weights and dropped marks are the portal's business, and a
  /// total the app worked out itself would quietly disagree with the one the
  /// student sees on the website.
  final double? score;
  final double? max;
  final String? letter;

  bool get isMarked => score != null || (letter ?? '').isNotEmpty;

  double? get fraction =>
      (score != null && max != null && max! > 0) ? score! / max! : null;

  int? get percent => fraction == null ? null : (fraction! * 100).round();

  String get label => courseCode == null ? courseName : '$courseCode $courseName';

  @override
  bool operator ==(Object other) =>
      other is CourseGrades &&
      other.courseCode == courseCode &&
      other.courseName == courseName &&
      other.score == score &&
      other.max == max &&
      other.letter == letter &&
      _sameEntries(other.entries, entries);

  static bool _sameEntries(List<GradeEntry> a, List<GradeEntry> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    courseCode,
    courseName,
    score,
    max,
    letter,
    entries.length,
  );

  @override
  String toString() => 'CourseGrades($label, ${entries.length} marks)';
}
