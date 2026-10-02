import 'package:meta/meta.dart';

/// What went wrong, as a code rather than a sentence.
///
/// Readme §8 wants every message to name the row in plain English. The words
/// themselves live in the ARB files, because they are shown to a person; the
/// domain stays free of Flutter and reports *what* happened, with the values
/// needed to say it.
enum ImportIssueCode {
  // --- errors: these block publishing ---
  /// The file has no row that looks like a header.
  missingHeader,

  /// A required column is absent from the header row.
  missingColumn,

  /// The file has a header but no data rows.
  noRows,

  /// A required value is blank.
  missingValue,

  /// The day column holds something that is not a day.
  unknownDay,

  /// A time could not be read.
  badTime,

  /// The end time is not after the start time.
  endBeforeStart,

  /// The week column is not all, odd or even.
  invalidWeek,

  /// The subgroup column is not all, 1 or 2.
  invalidSubgroup,

  /// The course short name matches no existing course.
  unknownCourse,

  // --- warnings: these do not block ---
  /// Two lessons sit on top of each other for the same students.
  overlap,

  /// A lesson longer than four hours. Usually a typo in the end time.
  tooLong,

  /// The same slot appears twice with the same details.
  duplicate,

  /// Times that match no period in the bell schedule.
  offBellSchedule,
}

enum ImportSeverity {
  /// Publishing is blocked until this is fixed.
  error,

  /// Worth looking at, but the admin may publish anyway.
  warning,
}

/// One thing to tell the admin about their file.
@immutable
final class ImportIssue {
  const ImportIssue({
    required this.code,
    required this.severity,
    this.row,
    this.otherRow,
    this.column,
    this.value,
    this.secondValue,
    this.number,
  });

  const ImportIssue.error(
    this.code, {
    this.row,
    this.otherRow,
    this.column,
    this.value,
    this.secondValue,
    this.number,
  }) : severity = ImportSeverity.error;

  const ImportIssue.warning(
    this.code, {
    this.row,
    this.otherRow,
    this.column,
    this.value,
    this.secondValue,
    this.number,
  }) : severity = ImportSeverity.warning;

  final ImportIssueCode code;
  final ImportSeverity severity;

  /// The row number as the admin sees it in their spreadsheet, counting the
  /// header as row 1.
  final int? row;

  /// The other row involved, for overlaps and duplicates.
  final int? otherRow;

  final String? column;
  final String? value;
  final String? secondValue;
  final int? number;

  bool get isError => severity == ImportSeverity.error;

  @override
  String toString() =>
      'ImportIssue(${severity.name}, ${code.name}, row $row, $column=$value)';
}
