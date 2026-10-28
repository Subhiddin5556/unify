import 'package:meta/meta.dart';

/// One mark: a midterm, a lab, a final — whatever a subject is assessed by.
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

  /// Null for work that has been set but not marked, which is a state worth
  /// showing rather than hiding.
  final double? score;

  /// What it was out of. Null when the portal reports marks on a scale it does
  /// not state, in which case nothing is turned into a percentage.
  final double? max;

  /// Its share of the subject, 0–1, when the portal says.
  final double? weight;

  /// `A`, `B+`, `зачёт` — shown exactly as sent.
  final String? letter;

  final DateTime? date;

  bool get isMarked => score != null || (letter ?? '').isNotEmpty;

  /// 0–1, or null when there is no scale to divide by.
  double? get fraction =>
      (score != null && max != null && max! > 0) ? score! / max! : null;

  int? get percent => fraction == null ? null : (fraction! * 100).round();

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

  /// The pieces of work behind the total, in the order the portal sent them.
  /// Empty when it publishes only a final figure, which the Grades card then
  /// shows without anything to expand.
  final List<GradeEntry> entries;

  /// The subject's own total.
  ///
  /// Not summed from [entries]: weights, dropped marks and resits are the
  /// registry's business, and a total the app worked out itself would quietly
  /// disagree with the one the student sees on the website.
  final double? score;
  final double? max;
  final String? letter;

  bool get isMarked => score != null || (letter ?? '').isNotEmpty;

  bool get hasBreakdown => entries.isNotEmpty;

  double? get fraction =>
      (score != null && max != null && max! > 0) ? score! / max! : null;

  int? get percent => fraction == null ? null : (fraction! * 100).round();

  String get label =>
      courseCode == null ? courseName : '$courseCode $courseName';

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
  int get hashCode =>
      Object.hash(courseCode, courseName, score, max, letter, entries.length);

  @override
  String toString() => 'CourseGrades($label, ${entries.length} marks)';
}

/// The grade point average, as the registry computes it.
@immutable
final class Gpa {
  const Gpa({this.current, this.cumulative, this.scale});

  /// This semester.
  final double? current;

  /// Over the whole degree so far.
  final double? cumulative;

  /// What it is out of — 4.0, or 5.0, or whatever the university uses. Shown
  /// beside the figure so "3.72" is never ambiguous.
  final double? scale;

  bool get isEmpty => current == null && cumulative == null;

  @override
  bool operator ==(Object other) =>
      other is Gpa &&
      other.current == current &&
      other.cumulative == cumulative &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(current, cumulative, scale);

  @override
  String toString() => 'Gpa($current / $cumulative out of $scale)';
}

/// What `GET grades/` came back with.
///
/// [available] is false when the portal has no such endpoint — which is where
/// things stand. An empty list and a missing endpoint look identical to a
/// student otherwise, and they are not the same thing: one means nothing has
/// been marked, the other means nothing can be shown.
@immutable
final class Grades {
  const Grades({
    this.courses = const <CourseGrades>[],
    this.gpa = const Gpa(),
    this.available = true,
  });

  static const Grades unavailable = Grades(available: false);

  final List<CourseGrades> courses;
  final Gpa gpa;
  final bool available;

  bool get isEmpty => courses.isEmpty && gpa.isEmpty;
}
