/// What kind of class this is. Shown as a chip on the lesson sheet.
enum LessonType {
  lecture,
  seminar,
  lab,
  practice,
  other;

  /// Accepts the values an admin realistically types in a spreadsheet.
  /// Unknown text is not an error — it falls back to [LessonType.lecture],
  /// which is what the template documents as the default.
  static LessonType parse(String? input) {
    final String text = (input ?? '').trim().toLowerCase();
    if (text.isEmpty) {
      return LessonType.lecture;
    }
    return LessonType.values.firstWhere(
      (LessonType t) => t.name == text,
      orElse: () => LessonType.other,
    );
  }
}

/// Which weeks a lesson runs in.
enum WeekParity {
  all,
  odd,
  even;

  /// Returns null for unrecognised text, because an invalid week **blocks**
  /// publishing and the validator needs to say so.
  static WeekParity? tryParse(String? input) {
    final String text = (input ?? '').trim().toLowerCase();
    if (text.isEmpty) {
      return WeekParity.all;
    }
    for (final WeekParity value in WeekParity.values) {
      if (value.name == text) {
        return value;
      }
    }
    return null;
  }

  /// Does a lesson with this parity run in a week that is [oddWeek]?
  bool runsIn({required bool oddWeek}) => switch (this) {
    WeekParity.all => true,
    WeekParity.odd => oddWeek,
    WeekParity.even => !oddWeek,
  };
}

/// What an admin did to one lesson on one date.
enum ChangeKind {
  /// The lesson still shows, struck through, with the admin's note.
  cancelled,

  /// Room, time, teacher or subject differs for this date only.
  modified,

  /// A lesson that is not in the weekly timetable at all.
  extra,
}

/// `0` means the whole group; a group may also split into subgroups 1 and 2.
abstract final class Subgroup {
  static const int all = 0;

  /// Matches every subgroup, including the specific ones.
  ///
  /// The admin editor needs this: resolving a day as [all] shows only the
  /// whole-group lessons, which would hide every split lab from the person
  /// whose job is to edit them. A student is never this.
  static const int every = -1;

  /// Returns null for anything that is not `all`, `1` or `2` — an invalid
  /// subgroup blocks publishing.
  static int? tryParse(String? input) {
    final String text = (input ?? '').trim().toLowerCase();
    if (text.isEmpty || text == 'all') {
      return all;
    }
    final int? number = int.tryParse(text);
    return (number == 1 || number == 2) ? number : null;
  }

  /// Does a lesson for [lessonSubgroup] belong to a student in [studentSubgroup]?
  static bool matches(int lessonSubgroup, int studentSubgroup) =>
      studentSubgroup == every ||
      lessonSubgroup == all ||
      lessonSubgroup == studentSubgroup;
}
