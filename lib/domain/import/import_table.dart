import 'package:meta/meta.dart';

/// A sheet of cells, however it was read.
///
/// `.csv` and `.xlsx` differ only in how they are turned into this, which is why
/// the reading lives in `lib/data/` and everything that *judges* the content
/// lives here in the domain and is testable without a file.
typedef ImportCells = List<List<String>>;

/// The columns the template defines. Readme §8.
enum ImportColumn {
  course(required: true, aliases: <String>['course']),
  day(required: true, aliases: <String>['day', 'weekday']),
  start(required: true, aliases: <String>['start', 'starttime']),
  end(required: true, aliases: <String>['end', 'endtime']),
  subject(required: true, aliases: <String>['subject']),
  type(required: false, aliases: <String>['type']),
  room(required: false, aliases: <String>['room']),
  building(required: false, aliases: <String>['building']),
  teacher(required: false, aliases: <String>['teacher']),
  week(required: false, aliases: <String>['week']),
  subgroup(required: false, aliases: <String>['subgroup']),
  notes(required: false, aliases: <String>['notes', 'note']);

  const ImportColumn({required this.required, required this.aliases});

  final bool required;

  /// Matched after lowercasing and dropping everything but letters, so
  /// "Start Time", "start_time" and "START TIME" all find `start`.
  final List<String> aliases;

  static String normalise(String header) =>
      header.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

  static ImportColumn? match(String header) {
    final String key = normalise(header);
    if (key.isEmpty) {
      return null;
    }
    for (final ImportColumn column in ImportColumn.values) {
      if (column.aliases.contains(key)) {
        return column;
      }
    }
    return null;
  }
}

/// One data row, addressed by column rather than by position.
@immutable
final class ImportRow {
  const ImportRow({required this.number, required this.values});

  /// As the admin sees it in their spreadsheet: the header is row 1, so the
  /// first lesson is row 2. Getting this wrong makes every message useless.
  final int number;

  final Map<ImportColumn, String> values;

  String? operator [](ImportColumn column) {
    final String? value = values[column]?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }
}

/// A sheet with its header understood.
@immutable
final class ImportTable {
  const ImportTable({required this.columns, required this.rows});

  /// Where each column was found. Columns may be in any order.
  final Map<ImportColumn, int> columns;

  final List<ImportRow> rows;

  bool has(ImportColumn column) => columns.containsKey(column);

  List<ImportColumn> get missingRequired => ImportColumn.values
      .where((ImportColumn c) => c.required && !columns.containsKey(c))
      .toList(growable: false);
}

/// Finds the header row and maps the rest against it.
///
/// The header does not have to be the first line: spreadsheets routinely start
/// with a title or a blank row, and refusing those would be a poor welcome.
ImportTable? readTable(ImportCells cells) {
  for (int index = 0; index < cells.length; index++) {
    final List<String> candidate = cells[index];
    final Map<ImportColumn, int> found = <ImportColumn, int>{};

    for (int column = 0; column < candidate.length; column++) {
      final ImportColumn? match = ImportColumn.match(candidate[column]);
      // First one wins, so a duplicated header column cannot silently shadow.
      if (match != null && !found.containsKey(match)) {
        found[match] = column;
      }
    }

    // A header has to carry enough to be one, rather than merely one word that
    // happens to say "notes".
    final bool looksLikeHeader =
        found.containsKey(ImportColumn.subject) && found.length >= 3;
    if (!looksLikeHeader) {
      continue;
    }

    final List<ImportRow> rows = <ImportRow>[];
    for (int r = index + 1; r < cells.length; r++) {
      final List<String> line = cells[r];
      if (line.every((String cell) => cell.trim().isEmpty)) {
        continue; // Blank rows are ignored, not reported.
      }
      rows.add(
        ImportRow(
          // +1 because spreadsheets count from 1.
          number: r + 1,
          values: <ImportColumn, String>{
            for (final MapEntry<ImportColumn, int> entry in found.entries)
              if (entry.value < line.length) entry.key: line[entry.value],
          },
        ),
      );
    }

    return ImportTable(columns: found, rows: rows);
  }
  return null;
}
