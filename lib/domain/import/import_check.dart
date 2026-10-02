import '../local_time.dart';
import '../models/enums.dart';
import '../models/timetable.dart';
import 'import_issue.dart';
import 'import_parse.dart';

/// Things worth mentioning that do not block publishing.
///
/// Readme §8 is explicit that these are warnings: overlapping lessons, lessons
/// longer than four hours, duplicate rows, and times that do not match the bell
/// schedule. A university timetable legitimately contains all four from time to
/// time, so none of them may stop an admin getting their week published.
List<ImportIssue> checkImport(
  ParsedImport parsed, {
  List<BellPeriod> bellPeriods = const <BellPeriod>[],
}) {
  final List<ImportIssue> issues = <ImportIssue>[];
  final List<ImportedLesson> all = parsed.lessons;

  /// Four hours. Longer than any single class, and the usual shape of a typo
  /// in the end time.
  const int longLessonMinutes = 4 * 60;

  for (int i = 0; i < all.length; i++) {
    final ImportedLesson a = all[i];

    if (minutesBetween(a.lesson.start, a.lesson.end) > longLessonMinutes) {
      issues.add(
        ImportIssue.warning(
          ImportIssueCode.tooLong,
          row: a.row,
          value: a.lesson.subject,
        ),
      );
    }

    if (bellPeriods.isNotEmpty && !_matchesBell(a.lesson, bellPeriods)) {
      issues.add(
        ImportIssue.warning(
          ImportIssueCode.offBellSchedule,
          row: a.row,
          value: a.lesson.start.format(),
          secondValue: a.lesson.end.format(),
        ),
      );
    }

    for (int j = i + 1; j < all.length; j++) {
      final ImportedLesson b = all[j];
      if (!_sameSlotAudience(a.lesson, b.lesson)) {
        continue;
      }

      // An exact repeat is a duplicate, which is more useful to be told than
      // "these two overlap" — so it is reported instead, not as well.
      if (a.lesson.start == b.lesson.start &&
          a.lesson.sameContentAs(b.lesson)) {
        issues.add(
          ImportIssue.warning(
            ImportIssueCode.duplicate,
            row: b.row,
            otherRow: a.row,
            value: b.lesson.subject,
          ),
        );
        continue;
      }

      if (_overlap(a.lesson, b.lesson)) {
        issues.add(
          ImportIssue.warning(
            ImportIssueCode.overlap,
            row: b.row,
            otherRow: a.row,
            value: b.lesson.subject,
            secondValue: a.lesson.subject,
          ),
        );
      }
    }
  }

  return issues;
}

/// Could the same student be in both of these?
///
/// Same course and day, with week parities and subgroups that can coincide. An
/// odd-week lesson and an even-week one never clash; subgroup 1 and subgroup 2
/// never clash; "all" clashes with everything.
bool _sameSlotAudience(Lesson a, Lesson b) {
  if (a.courseId != b.courseId || a.weekday != b.weekday) {
    return false;
  }
  final bool weeksCanCoincide =
      a.week == WeekParity.all || b.week == WeekParity.all || a.week == b.week;
  final bool subgroupsCanCoincide =
      a.subgroup == Subgroup.all ||
      b.subgroup == Subgroup.all ||
      a.subgroup == b.subgroup;
  return weeksCanCoincide && subgroupsCanCoincide;
}

/// Half-open, so a lesson ending at 09:20 and one starting at 09:20 do not clash.
bool _overlap(Lesson a, Lesson b) =>
    a.start < b.end && b.start < a.end;

bool _matchesBell(Lesson lesson, List<BellPeriod> periods) => periods.any(
  (BellPeriod p) => p.start == lesson.start && p.end == lesson.end,
);
