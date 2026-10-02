import 'package:meta/meta.dart';

import '../local_time.dart';
import '../models/course.dart';
import '../models/enums.dart';
import '../models/timetable.dart';
import '../weekday.dart';
import 'import_issue.dart';
import 'import_table.dart';

/// A lesson, and the row of the file it came from.
///
/// The row number travels with the lesson because every later message — an
/// overlap, a duplicate, a lesson that is somehow nine hours long — has to point
/// the admin back at a line in their spreadsheet.
@immutable
final class ImportedLesson {
  const ImportedLesson({required this.row, required this.lesson});

  final int row;
  final Lesson lesson;
}

/// What a file turned out to contain.
@immutable
final class ParsedImport {
  const ParsedImport({
    this.lessons = const <ImportedLesson>[],
    this.issues = const <ImportIssue>[],
    this.unknownCourses = const <String>{},
    this.courseIds = const <String>{},
  });

  /// Only the rows that parsed cleanly. A row with an error contributes nothing.
  final List<ImportedLesson> lessons;

  final List<ImportIssue> issues;

  /// Short names in the file that match no existing course. The admin may tap
  /// "Create these courses", which is the one thing that turns this from an
  /// error into an instruction.
  final Set<String> unknownCourses;

  /// The courses this file is about — the ones a publish would replace.
  final Set<String> courseIds;

  bool get hasErrors => issues.any((ImportIssue i) => i.isError);

  List<ImportIssue> get errors =>
      issues.where((ImportIssue i) => i.isError).toList(growable: false);

  List<ImportIssue> get warnings =>
      issues.where((ImportIssue i) => !i.isError).toList(growable: false);
}

/// Reads a sheet into lessons, reporting everything wrong with it.
///
/// Readme §8: headers are case-insensitive, columns may be in any order, blank
/// rows are ignored, and every message names its row.
///
/// A row with an error is left out of [ParsedImport.lessons] but still reported,
/// so the admin sees *all* the problems at once rather than one per attempt.
ParsedImport parseImport({
  required ImportCells cells,
  required List<Course> courses,
  bool createMissingCourses = false,
}) {
  final ImportTable? table = readTable(cells);
  if (table == null) {
    return const ParsedImport(
      issues: <ImportIssue>[ImportIssue.error(ImportIssueCode.missingHeader)],
    );
  }

  final List<ImportIssue> issues = <ImportIssue>[];

  for (final ImportColumn missing in table.missingRequired) {
    issues.add(
      ImportIssue.error(ImportIssueCode.missingColumn, column: missing.name),
    );
  }
  if (issues.isNotEmpty) {
    return ParsedImport(issues: issues);
  }

  if (table.rows.isEmpty) {
    return const ParsedImport(
      issues: <ImportIssue>[ImportIssue.error(ImportIssueCode.noRows)],
    );
  }

  // Courses are matched by short name, case-insensitively.
  final Map<String, Course> byShortName = <String, Course>{
    for (final Course course in courses) course.shortName.toLowerCase(): course,
  };

  final List<ImportedLesson> lessons = <ImportedLesson>[];
  final Set<String> unknownCourses = <String>{};
  final Set<String> courseIds = <String>{};

  for (final ImportRow row in table.rows) {
    bool rowFailed = false;

    void fail(ImportIssue issue) {
      issues.add(issue);
      rowFailed = true;
    }

    // --- course ---
    final String? courseName = row[ImportColumn.course];
    Course? course;
    if (courseName == null) {
      fail(
        ImportIssue.error(
          ImportIssueCode.missingValue,
          row: row.number,
          column: ImportColumn.course.name,
        ),
      );
    } else {
      course = byShortName[courseName.toLowerCase()];
      if (course == null) {
        unknownCourses.add(courseName);
        if (!createMissingCourses) {
          fail(
            ImportIssue.error(
              ImportIssueCode.unknownCourse,
              row: row.number,
              value: courseName,
            ),
          );
        }
      } else {
        courseIds.add(course.id);
      }
    }

    // --- day ---
    final String? dayText = row[ImportColumn.day];
    int? weekday;
    if (dayText == null) {
      fail(
        ImportIssue.error(
          ImportIssueCode.missingValue,
          row: row.number,
          column: ImportColumn.day.name,
        ),
      );
    } else {
      weekday = Weekday.tryParse(dayText);
      if (weekday == null) {
        fail(
          ImportIssue.error(
            ImportIssueCode.unknownDay,
            row: row.number,
            value: dayText,
          ),
        );
      }
    }

    // --- times ---
    final LocalTime? start = _time(
      row,
      ImportColumn.start,
      issues,
      () => rowFailed = true,
    );
    final LocalTime? end = _time(
      row,
      ImportColumn.end,
      issues,
      () => rowFailed = true,
    );

    if (start != null && end != null && end <= start) {
      fail(
        ImportIssue.error(
          ImportIssueCode.endBeforeStart,
          row: row.number,
          value: end.format(),
          secondValue: start.format(),
        ),
      );
    }

    // --- subject ---
    final String? subject = row[ImportColumn.subject];
    if (subject == null) {
      fail(
        ImportIssue.error(
          ImportIssueCode.missingValue,
          row: row.number,
          column: ImportColumn.subject.name,
        ),
      );
    }

    // --- week and subgroup ---
    final String? weekText = row[ImportColumn.week];
    final WeekParity? week = WeekParity.tryParse(weekText);
    if (week == null) {
      fail(
        ImportIssue.error(
          ImportIssueCode.invalidWeek,
          row: row.number,
          value: weekText,
        ),
      );
    }

    final String? subgroupText = row[ImportColumn.subgroup];
    final int? subgroup = Subgroup.tryParse(subgroupText);
    if (subgroup == null) {
      fail(
        ImportIssue.error(
          ImportIssueCode.invalidSubgroup,
          row: row.number,
          value: subgroupText,
        ),
      );
    }

    if (rowFailed ||
        course == null ||
        weekday == null ||
        start == null ||
        end == null ||
        subject == null ||
        week == null ||
        subgroup == null) {
      continue;
    }

    lessons.add(
      ImportedLesson(
        row: row.number,
        lesson: Lesson(
          // A placeholder: publishing inserts fresh rows, and the diff matches on
          // the slot rather than on an id.
          id: 'import-${row.number}',
          courseId: course.id,
          weekday: weekday,
          start: start,
          end: end,
          subject: subject,
          type: LessonType.parse(row[ImportColumn.type]),
          room: row[ImportColumn.room],
          building: row[ImportColumn.building],
          teacher: row[ImportColumn.teacher],
          week: week,
          subgroup: subgroup,
          notes: row[ImportColumn.notes],
        ),
      ),
    );
  }

  return ParsedImport(
    lessons: lessons,
    issues: issues,
    unknownCourses: unknownCourses,
    courseIds: courseIds,
  );
}

LocalTime? _time(
  ImportRow row,
  ImportColumn column,
  List<ImportIssue> issues,
  void Function() markFailed,
) {
  final String? text = row[column];
  if (text == null) {
    issues.add(
      ImportIssue.error(
        ImportIssueCode.missingValue,
        row: row.number,
        column: column.name,
      ),
    );
    markFailed();
    return null;
  }
  final LocalTime? parsed = LocalTime.tryParse(text);
  if (parsed == null) {
    issues.add(
      ImportIssue.error(
        ImportIssueCode.badTime,
        row: row.number,
        column: column.name,
        value: text,
      ),
    );
    markFailed();
  }
  return parsed;
}

/// Just the lessons, for publishing.
extension ParsedImportLessons on ParsedImport {
  List<Lesson> get plainLessons =>
      lessons.map((ImportedLesson l) => l.lesson).toList(growable: false);
}
