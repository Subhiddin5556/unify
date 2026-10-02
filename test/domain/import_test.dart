import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/import/sheet_readers.dart';
import 'package:unify/domain/import/import_check.dart';
import 'package:unify/domain/import/import_diff.dart';
import 'package:unify/domain/import/import_issue.dart';
import 'package:unify/domain/import/import_parse.dart';
import 'package:unify/domain/import/import_table.dart';
import 'package:unify/domain/models.dart';

Course _course(String shortName, String id) => Course(
  id: id,
  shortName: shortName,
  title: shortName,
  hasSubgroups: true,
  updatedAt: DateTime(2026),
);

final List<Course> kCourses = <Course>[
  _course('CS-2A', 'c1'),
  _course('CS-2B', 'c2'),
  _course('MATH-1A', 'c3'),
];

const String kHeader =
    'course,day,start,end,subject,type,room,building,teacher,week,subgroup,notes';

ParsedImport parseCsv(String csv, {bool createMissing = false}) => parseImport(
  cells: SheetReaders.fromCsv(csv),
  courses: kCourses,
  createMissingCourses: createMissing,
);

bool _has(List<ImportIssue> issues, ImportIssueCode code, {int? row}) =>
    issues.any((ImportIssue i) => i.code == code && (row == null || i.row == row));

void main() {
  group('reading the sheet', () {
    test('the real sample file parses with no errors at all', () {
      final String csv = File('templates/sample-timetable.csv').readAsStringSync();
      final ParsedImport parsed = parseCsv(csv);

      expect(parsed.errors, isEmpty, reason: parsed.errors.toString());
      expect(parsed.lessons, hasLength(44));
      expect(parsed.courseIds, <String>{'c1', 'c2', 'c3'});
    });

    test('columns may be in any order, and headers are case-insensitive', () {
      final ParsedImport parsed = parseCsv(
        'SUBJECT,Day,COURSE,End,start\n'
        'Linear Algebra,Monday,CS-2A,09:20,08:00\n',
      );
      expect(parsed.errors, isEmpty);
      final Lesson lesson = parsed.lessons.single.lesson;
      expect(lesson.subject, 'Linear Algebra');
      expect(lesson.weekday, DateTime.monday);
      expect(lesson.start, const LocalTime(8, 0));
      expect(lesson.end, const LocalTime(9, 20));
    });

    test('a title row above the header is skipped', () {
      final ParsedImport parsed = parseCsv(
        'Autumn semester timetable,,,,\n'
        '\n'
        '$kHeader\n'
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,,,,,,\n',
      );
      expect(parsed.errors, isEmpty);
      expect(parsed.lessons, hasLength(1));
    });

    test('blank rows are ignored but do not shift the row numbers', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\n'
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,,,,,,\n'
        ',,,,,,,,,,,\n'
        'CS-2A,NotADay,08:00,09:20,Physics,,,,,,,\n',
      );
      // The bad row is the fourth line of the file, so it is row 4.
      expect(_has(parsed.errors, ImportIssueCode.unknownDay, row: 4), isTrue);
    });

    test('the shipped .xlsx template parses through the Excel reader', () {
      // The whole xlsx path, end to end: the generated workbook, read back as
      // cells, understood as a table, and parsed into lessons.
      final ImportCells cells = SheetReaders.fromExcel(
        File('templates/unify-timetable-template.xlsx').readAsBytesSync(),
      );
      final ParsedImport parsed = parseImport(
        cells: cells,
        courses: kCourses,
      );

      expect(parsed.errors, isEmpty, reason: parsed.errors.toString());
      expect(parsed.lessons, hasLength(3));

      final Lesson first = parsed.lessons.first.lesson;
      expect(first.subject, 'Linear Algebra');
      expect(first.weekday, DateTime.monday);
      expect(first.start, const LocalTime(8, 0));

      // The second sheet is the instructions, and must not be read as lessons.
      final Lesson lab = parsed.lessons[1].lesson;
      expect(lab.type, LessonType.lab);
      expect(lab.subgroup, 1);
      expect(parsed.lessons[2].lesson.week, WeekParity.odd);
    });

    test('a file with no header at all says so once', () {
      final ParsedImport parsed = parseCsv('just,some,numbers\n1,2,3\n');
      expect(parsed.errors.single.code, ImportIssueCode.missingHeader);
    });

    test('a missing required column is named', () {
      final ParsedImport parsed = parseCsv(
        'course,day,start,subject\nCS-2A,Monday,08:00,Linear Algebra\n',
      );
      expect(
        parsed.errors.map((ImportIssue i) => i.column),
        contains(ImportColumn.end.name),
      );
    });

    test('a header with no rows under it is reported', () {
      final ParsedImport parsed = parseCsv('$kHeader\n');
      expect(parsed.errors.single.code, ImportIssueCode.noRows);
    });
  });

  group('day and time formats', () {
    test('every documented day format is accepted', () {
      for (final (String text, int expected) in <(String, int)>[
        ('Monday', 1),
        ('monday', 1),
        ('Mon', 1),
        ('MON', 1),
        ('1', 1),
        ('Saturday', 6),
        ('Sat', 6),
        ('6', 6),
        ('7', 7),
      ]) {
        final ParsedImport parsed = parseCsv(
          '$kHeader\nCS-2A,$text,08:00,09:20,Linear Algebra,,,,,,,\n',
        );
        expect(parsed.errors, isEmpty, reason: 'day "$text"');
        expect(parsed.lessons.single.lesson.weekday, expected, reason: text);
      }
    });

    test('every documented time format is accepted', () {
      for (final String text in <String>['08:00', '8:00', '8.00', '08.00']) {
        final ParsedImport parsed = parseCsv(
          '$kHeader\nCS-2A,Monday,$text,09:20,Linear Algebra,,,,,,,\n',
        );
        expect(parsed.errors, isEmpty, reason: 'time "$text"');
        expect(parsed.lessons.single.lesson.start, const LocalTime(8, 0));
      }
    });

    test('week and subgroup default to all when blank', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\nCS-2A,Monday,08:00,09:20,Linear Algebra,,,,,,,\n',
      );
      final Lesson lesson = parsed.lessons.single.lesson;
      expect(lesson.week, WeekParity.all);
      expect(lesson.subgroup, Subgroup.all);
      expect(lesson.type, LessonType.lecture);
    });
  });

  group('errors block publishing', () {
    test('a missing required value names its column and row', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\nCS-2A,Monday,08:00,09:20,,,,,,,,\n',
      );
      final ImportIssue issue = parsed.errors.single;
      expect(issue.code, ImportIssueCode.missingValue);
      expect(issue.column, ImportColumn.subject.name);
      expect(issue.row, 2);
    });

    test('an end time before the start carries both times', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\nCS-2A,Monday,10:00,09:20,Linear Algebra,,,,,,,\n',
      );
      final ImportIssue issue = parsed.errors.single;
      expect(issue.code, ImportIssueCode.endBeforeStart);
      expect(issue.row, 2);
      // The message reads "row 2: end time 09:20 is before start time 10:00".
      expect(issue.value, '09:20');
      expect(issue.secondValue, '10:00');
    });

    test('equal start and end is an error, not a zero-length lesson', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\nCS-2A,Monday,09:20,09:20,Linear Algebra,,,,,,,\n',
      );
      expect(_has(parsed.errors, ImportIssueCode.endBeforeStart), isTrue);
    });

    test('a bad time, an unknown day, a bad week and a bad subgroup', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\n'
        'CS-2A,Monday,half past,09:20,Linear Algebra,,,,,,,\n'
        'CS-2A,Someday,08:00,09:20,Linear Algebra,,,,,,,\n'
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,,,,fortnightly,,\n'
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,,,,,3,\n',
      );
      expect(_has(parsed.errors, ImportIssueCode.badTime, row: 2), isTrue);
      expect(_has(parsed.errors, ImportIssueCode.unknownDay, row: 3), isTrue);
      expect(_has(parsed.errors, ImportIssueCode.invalidWeek, row: 4), isTrue);
      expect(_has(parsed.errors, ImportIssueCode.invalidSubgroup, row: 5), isTrue);
      // None of those rows produced a lesson.
      expect(parsed.lessons, isEmpty);
    });

    test('every bad row is reported, not just the first', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\n'
        'CS-2A,Nope,08:00,09:20,A,,,,,,,\n'
        'CS-2A,Nope,08:00,09:20,B,,,,,,,\n'
        'CS-2A,Nope,08:00,09:20,C,,,,,,,\n',
      );
      expect(parsed.errors, hasLength(3));
    });

    test('an unknown course blocks, unless the admin opts to create it', () {
      const String csv =
          '$kHeader\nPHYS-1A,Monday,08:00,09:20,Mechanics,,,,,,,\n';

      final ParsedImport blocked = parseCsv(csv);
      expect(_has(blocked.errors, ImportIssueCode.unknownCourse), isTrue);
      expect(blocked.unknownCourses, <String>{'PHYS-1A'});

      final ParsedImport allowed = parseCsv(csv, createMissing: true);
      expect(allowed.errors, isEmpty);
      expect(allowed.unknownCourses, <String>{'PHYS-1A'});
    });

    test('course names match case-insensitively', () {
      final ParsedImport parsed = parseCsv(
        '$kHeader\ncs-2a,Monday,08:00,09:20,Linear Algebra,,,,,,,\n',
      );
      expect(parsed.errors, isEmpty);
      expect(parsed.lessons.single.lesson.courseId, 'c1');
    });
  });

  group('warnings do not block', () {
    ParsedImport lessons(String rows) => parseCsv('$kHeader\n$rows');

    test('two lessons that overlap for the same students', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,,,,,,\n'
        'CS-2A,Monday,09:00,10:20,Data Structures,,,,,,,\n',
      );
      final List<ImportIssue> warnings = checkImport(parsed);
      expect(_has(warnings, ImportIssueCode.overlap, row: 3), isTrue);
      // A warning never stops a publish.
      expect(parsed.hasErrors, isFalse);
    });

    test('back-to-back lessons do not count as overlapping', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,,,,,,\n'
        'CS-2A,Monday,09:20,10:40,Data Structures,,,,,,,\n',
      );
      expect(_has(checkImport(parsed), ImportIssueCode.overlap), isFalse);
    });

    test('odd and even week lessons in the same slot never clash', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,08:00,09:20,Architecture Lab,,,,,odd,,\n'
        'CS-2A,Monday,08:00,09:20,Operating Systems,,,,,even,,\n',
      );
      expect(_has(checkImport(parsed), ImportIssueCode.overlap), isFalse);
    });

    test('different subgroups in the same slot never clash', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,11:00,12:20,Lab,lab,Lab 3,,,,1,\n'
        'CS-2A,Monday,11:00,12:20,Lab,lab,Lab 4,,,,2,\n',
      );
      expect(_has(checkImport(parsed), ImportIssueCode.overlap), isFalse);
    });

    test('a whole-group lesson does clash with a subgroup one', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,11:00,12:20,Lecture,,,,,,,\n'
        'CS-2A,Monday,11:30,12:50,Lab,lab,Lab 3,,,,1,\n',
      );
      expect(_has(checkImport(parsed), ImportIssueCode.overlap), isTrue);
    });

    test('an identical repeat is reported as a duplicate, not an overlap', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,204,,,,,\n'
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,204,,,,,\n',
      );
      final List<ImportIssue> warnings = checkImport(parsed);
      expect(_has(warnings, ImportIssueCode.duplicate), isTrue);
      expect(_has(warnings, ImportIssueCode.overlap), isFalse);
    });

    test('a lesson longer than four hours', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,08:00,14:00,Field Trip,,,,,,,\n',
      );
      expect(_has(checkImport(parsed), ImportIssueCode.tooLong), isTrue);
    });

    test('times that match no bell period', () {
      final ParsedImport parsed = lessons(
        'CS-2A,Monday,08:05,09:25,Linear Algebra,,,,,,,\n',
      );
      const List<BellPeriod> bells = <BellPeriod>[
        BellPeriod(number: 1, start: LocalTime(8, 0), end: LocalTime(9, 20)),
      ];
      expect(
        _has(checkImport(parsed, bellPeriods: bells), ImportIssueCode.offBellSchedule),
        isTrue,
      );
      // With no bell schedule configured, there is nothing to be off.
      expect(_has(checkImport(parsed), ImportIssueCode.offBellSchedule), isFalse);
    });
  });

  group('the preview', () {
    const Lesson existingA = Lesson(
      id: 'e1',
      courseId: 'c1',
      weekday: DateTime.monday,
      start: LocalTime(8, 0),
      end: LocalTime(9, 20),
      subject: 'Linear Algebra',
      room: '204',
    );
    const Lesson existingB = Lesson(
      id: 'e2',
      courseId: 'c1',
      weekday: DateTime.monday,
      start: LocalTime(9, 30),
      end: LocalTime(10, 50),
      subject: 'Data Structures',
      room: '204',
    );

    ImportPreview preview(
      String rows, {
      List<Lesson> existing = const <Lesson>[],
      List<LessonChange> changes = const <LessonChange>[],
    }) => buildPreview(
      parsed: parseCsv('$kHeader\n$rows'),
      existing: existing,
      courses: kCourses,
      existingChanges: changes,
    );

    test('an untouched slot counts as unchanged, not as changed', () {
      final ImportPreview result = preview(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,204,,,,,\n',
        existing: <Lesson>[existingA],
      );
      expect(result.unchangedCount, 1);
      expect(result.changedCount, 0);
      expect(result.addedCount, 0);
      expect(result.removedCount, 0);
      expect(result.hasChanges, isFalse);
    });

    test('the same slot with different details is a change, with before/after', () {
      final ImportPreview result = preview(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,311,,,,,\n',
        existing: <Lesson>[existingA],
      );
      expect(result.changedCount, 1);
      final ChangedLesson change = result.courses.single.changed.single;
      expect(change.before.room, '204');
      expect(change.after.room, '311');
      expect(
        change.differences.map((({String field, String? before, String? after}) d) => d.field),
        <String>['room'],
      );
    });

    test('a different start time is a new slot, not a change', () {
      final ImportPreview result = preview(
        'CS-2A,Monday,08:30,09:50,Linear Algebra,,204,,,,,\n',
        existing: <Lesson>[existingA],
      );
      expect(result.addedCount, 1);
      expect(result.removedCount, 1);
      expect(result.changedCount, 0);
    });

    test('a slot missing from the file is removed', () {
      final ImportPreview result = preview(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,204,,,,,\n',
        existing: <Lesson>[existingA, existingB],
      );
      expect(result.removedCount, 1);
      expect(result.courses.single.removed.single.subject, 'Data Structures');
    });

    test('courses the file does not mention are left out entirely', () {
      final Lesson otherCourse = existingA.copyWith(id: 'x', courseId: 'c2');
      final ImportPreview result = preview(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,204,,,,,\n',
        existing: <Lesson>[existingA, otherCourse],
      );
      expect(result.courses.map((CourseDiff c) => c.courseId), <String>['c1']);
      expect(result.removedCount, 0);
    });

    test('a one-day change on a removed lesson is flagged as going with it', () {
      final LessonChange cancellation = LessonChange(
        id: 'ch1',
        courseId: 'c1',
        date: DateTime(2026, 10, 5),
        kind: ChangeKind.cancelled,
        lessonId: 'e2',
        createdAt: DateTime(2026, 10),
      );
      final ImportPreview result = preview(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,204,,,,,\n',
        existing: <Lesson>[existingA, existingB],
        changes: <LessonChange>[cancellation],
      );
      expect(result.orphanedChangeCount, 1);
      expect(result.courses.single.orphanedChanges.single.id, 'ch1');
    });

    test('a change on a lesson that survives is not flagged', () {
      final LessonChange cancellation = LessonChange(
        id: 'ch1',
        courseId: 'c1',
        date: DateTime(2026, 10, 5),
        kind: ChangeKind.cancelled,
        lessonId: 'e1',
        createdAt: DateTime(2026, 10),
      );
      final ImportPreview result = preview(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,204,,,,,\n',
        existing: <Lesson>[existingA],
        changes: <LessonChange>[cancellation],
      );
      expect(result.orphanedChangeCount, 0);
    });

    test('the summary reads like a sentence', () {
      final ImportPreview result = preview(
        'CS-2A,Monday,08:00,09:20,Linear Algebra,,311,,,,,\n'
        'CS-2A,Tuesday,08:00,09:20,Physics,,101,,,,,\n',
        existing: <Lesson>[existingA, existingB],
      );
      expect(result.summary, '1 added, 1 changed, 1 removed');
    });
  });
}
