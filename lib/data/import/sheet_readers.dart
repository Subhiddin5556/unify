import 'dart:convert';
import 'dart:typed_data';

// `show Csv`: package:csv also exports a top-level `excel` value, which would
// collide with the Excel package imported below.
import 'package:csv/csv.dart' show Csv;
import 'package:excel/excel.dart';

import '../../domain/import/import_table.dart';

/// Turns a file into the plain grid the domain judges.
///
/// `.csv` and `.xlsx` differ only here. Everything that decides whether the
/// content is any good lives in `lib/domain/import/` and is tested without a
/// file in sight.
abstract final class SheetReaders {
  /// Reads CSV text.
  ///
  /// Spreadsheets export with any of three line endings and sometimes with a
  /// byte-order mark, and a BOM on the first header would stop `course` being
  /// recognised — so it is stripped rather than puzzled over.
  static ImportCells fromCsv(String text) {
    final String cleaned = text.startsWith('﻿') ? text.substring(1) : text;

    // Everything stays text, which is the default: a room called "204" must not
    // become an int, and a time written "8.00" must not become a double.
    //
    // Blank lines are kept, so row numbers still match what the admin sees in
    // their spreadsheet. readTable ignores them.
    final Csv parser = Csv(skipEmptyLines: false);

    final List<List<dynamic>> rows = parser.decode(
      cleaned.replaceAll('\r\n', '\n').replaceAll('\r', '\n'),
    );

    return rows
        .map(
          (List<dynamic> row) =>
              row.map((dynamic cell) => cell?.toString() ?? '').toList(growable: false),
        )
        .toList(growable: false);
  }

  /// Reads CSV from bytes, which is how a picked file arrives.
  static ImportCells fromCsvBytes(Uint8List bytes) =>
      fromCsv(utf8.decode(bytes, allowMalformed: true));

  /// Reads the first sheet of an `.xlsx` workbook.
  ///
  /// The template's second sheet is the "How to fill" instructions, so only the
  /// first is read. Cells come back as their displayed text, because a time
  /// typed as `08:00` may be stored as a number and the domain parses text.
  static ImportCells fromExcel(Uint8List bytes) {
    final Excel workbook = Excel.decodeBytes(bytes);
    final String? first = workbook.tables.keys.isEmpty
        ? null
        : workbook.tables.keys.first;
    if (first == null) {
      return const <List<String>>[];
    }

    final Sheet sheet = workbook.tables[first]!;
    return sheet.rows
        .map(
          (List<Data?> row) =>
              row.map(_cellText).toList(growable: false),
        )
        .toList(growable: false);
  }

  /// A cell as the admin sees it in the spreadsheet.
  static String _cellText(Data? cell) {
    final CellValue? value = cell?.value;
    return switch (value) {
      null => '',
      TextCellValue() => value.value.text ?? '',
      // A time typed into a spreadsheet is often stored as one of these.
      TimeCellValue() =>
        '${value.hour.toString().padLeft(2, '0')}:'
            '${value.minute.toString().padLeft(2, '0')}',
      DateTimeCellValue() =>
        '${value.hour.toString().padLeft(2, '0')}:'
            '${value.minute.toString().padLeft(2, '0')}',
      IntCellValue() => value.value.toString(),
      DoubleCellValue() => value.value.toString(),
      BoolCellValue() => value.value.toString(),
      DateCellValue() => value.asDateTimeLocal().toIso8601String(),
      FormulaCellValue() => value.formula,
    };
  }
}
