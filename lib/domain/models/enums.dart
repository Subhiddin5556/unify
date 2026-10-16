/// What kind of class this is. Shown as a chip on the lesson sheet.
enum LessonType {
  lecture,
  seminar,
  lab,
  practice,

  /// An exam, a midterm or a final. The portal publishes these in the same
  /// list as everything else, and a student scrolling to December needs to see
  /// at a glance which of those entries is the one that counts.
  exam,
  other;

  /// Whether this is the kind of thing a student plans a week around.
  bool get isAssessment => this == LessonType.exam;
}
