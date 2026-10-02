// Generates templates/unify-timetable-template.xlsx.
//
// Readme §8 asks for a template with a header row, three example rows, and a
// second sheet named "How to fill" that explains every column. The admin panel's
// "Get template" button shares this file.
//
// Regenerate with:
//     dart run tool/make_template.dart
import 'dart:io';

import 'package:excel/excel.dart';

/// Every column, with what the validator will accept.
const List<(String name, String required, String example, String allowed)>
_columns = <(String, String, String, String)>[
  ('course', 'yes', 'CS-2A', 'An existing course short name. Case does not matter.'),
  ('day', 'yes', 'Monday', 'Monday to Sunday, Mon to Sun, or 1 to 7.'),
  ('start', 'yes', '08:00', '24-hour time. 8:00 and 8.00 also work.'),
  ('end', 'yes', '09:20', 'Must be after the start time.'),
  ('subject', 'yes', 'Linear Algebra', 'Any text.'),
  ('type', 'no', 'Lecture', 'Lecture, Seminar, Lab, Practice or Other. Blank means Lecture.'),
  ('room', 'no', '204', 'Any text.'),
  ('building', 'no', 'Main', 'Any text.'),
  ('teacher', 'no', 'Dr. Elena Vasquez', 'Any text.'),
  ('week', 'no', 'all', 'all, odd or even. Blank means all.'),
  ('subgroup', 'no', 'all', 'all, 1 or 2. Blank means all.'),
  ('notes', 'no', 'Bring a laptop', 'Any text. Students see this on the lesson.'),
];

const List<List<String>> _examples = <List<String>>[
  <String>['CS-2A', 'Monday', '08:00', '09:20', 'Linear Algebra', 'Lecture',
    '204', 'Main', 'Dr. Elena Vasquez', 'all', 'all', ''],
  <String>['CS-2A', 'Monday', '11:00', '12:20', 'Data Structures', 'Lab',
    'Lab 3', 'Science', 'Marcus Reed', 'all', '1', 'Bring a laptop'],
  <String>['CS-2A', 'Wednesday', '09:30', '10:50', 'Computer Architecture',
    'Lab', 'Lab 3', 'Science', 'Dr. Priya Nair', 'odd', 'all', ''],
];

void _write(Sheet sheet, int row, List<String> values) {
  for (int column = 0; column < values.length; column++) {
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row))
        .value = TextCellValue(values[column]);
  }
}

void main() {
  final Excel workbook = Excel.createExcel();

  // Sheet one: the thing an admin actually fills in.
  const String timetable = 'Timetable';
  workbook.rename(workbook.getDefaultSheet()!, timetable);
  final Sheet sheet = workbook[timetable];

  _write(sheet, 0, _columns.map((
    (String name, String required, String example, String allowed) c,
  ) => c.$1).toList());

  for (int i = 0; i < _examples.length; i++) {
    _write(sheet, i + 1, _examples[i]);
  }

  // Sheet two: what every column means.
  const String help = 'How to fill';
  final Sheet guide = workbook[help];

  _write(guide, 0, <String>['Column', 'Required', 'Example', 'What goes in it']);
  for (int i = 0; i < _columns.length; i++) {
    final (String name, String required, String example, String allowed) c =
        _columns[i];
    _write(guide, i + 1, <String>[c.$1, c.$2, c.$3, c.$4]);
  }

  final int notesRow = _columns.length + 2;
  _write(guide, notesRow, <String>['One row is one lesson that repeats every week.']);
  _write(guide, notesRow + 1, <String>['Columns may be in any order, and headings are not case-sensitive.']);
  _write(guide, notesRow + 2, <String>['Blank rows are ignored.']);
  _write(guide, notesRow + 3, <String>['Use the week column for lessons that run every other week.']);
  _write(guide, notesRow + 4, <String>['Use the subgroup column when the group splits for labs or languages.']);
  _write(guide, notesRow + 5, <String>['Unify checks the file and shows you what will change before anything is published.']);

  final List<int>? bytes = workbook.encode();
  if (bytes == null) {
    stderr.writeln('failed to encode the workbook');
    exitCode = 1;
    return;
  }

  final File out = File('templates/unify-timetable-template.xlsx');
  out.writeAsBytesSync(bytes);
  stdout.writeln(
    'wrote ${out.path} — ${_columns.length} columns, '
    '${_examples.length} example rows, 2 sheets',
  );
}
