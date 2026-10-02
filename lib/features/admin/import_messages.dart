import '../../domain/import/import_issue.dart';
import '../../l10n/app_localizations.dart';

/// Turns an [ImportIssue] into the sentence an admin reads.
///
/// Readme §8: "Every message names the row in plain English, for example:
/// 'Row 14: end time 09:20 is before start time 10:00.'" The domain reports a
/// code and the values; the words are assembled here, where they can be
/// translated.
String importMessage(L l10n, ImportIssue issue) {
  final String body = switch (issue.code) {
    ImportIssueCode.missingHeader => l10n.importMissingHeader,
    ImportIssueCode.missingColumn => l10n.importMissingColumn(
      issue.column ?? '',
    ),
    ImportIssueCode.noRows => l10n.importNoRows,
    ImportIssueCode.missingValue => l10n.importMissingValue(issue.column ?? ''),
    ImportIssueCode.unknownDay => l10n.importUnknownDay(issue.value ?? ''),
    ImportIssueCode.badTime => l10n.importBadTime(
      issue.value ?? '',
      issue.column ?? '',
    ),
    ImportIssueCode.endBeforeStart => l10n.importEndBeforeStart(
      issue.value ?? '',
      issue.secondValue ?? '',
    ),
    ImportIssueCode.invalidWeek => l10n.importInvalidWeek(issue.value ?? ''),
    ImportIssueCode.invalidSubgroup => l10n.importInvalidSubgroup(
      issue.value ?? '',
    ),
    ImportIssueCode.unknownCourse => l10n.importUnknownCourse(
      issue.value ?? '',
    ),
    ImportIssueCode.overlap => l10n.importOverlap(
      issue.value ?? '',
      issue.secondValue ?? '',
      issue.otherRow ?? 0,
    ),
    ImportIssueCode.tooLong => l10n.importTooLong(issue.value ?? ''),
    ImportIssueCode.duplicate => l10n.importDuplicate(issue.otherRow ?? 0),
    ImportIssueCode.offBellSchedule => l10n.importOffBellSchedule(
      issue.value ?? '',
      issue.secondValue ?? '',
    ),
  };

  // File-level problems have no row to point at.
  final int? row = issue.row;
  return row == null ? body : l10n.importRowPrefix(row, body);
}
