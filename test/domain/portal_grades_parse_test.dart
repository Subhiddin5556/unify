import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_grades_parse.dart';
import 'package:unify/domain/models.dart';

/// A reply in the shape the portal really sends, abridged from a live one.
///
/// Three courses, chosen because each one broke an assumption the first
/// version of this parser made: an ordinary exam course part-marked, a
/// pass/fail course with no `final` at all, and a marked component with no
/// date on it.
const String _reply = '''
{
  "semesters": [
    {
      "semester_id": 17,
      "semester_name": "2026-2027 · 1",
      "is_active": true,
      "courses": [
        {
          "course_name": "CS 105 — Information technology",
          "teacher": "Kholiqov Odina",
          "section": "For CS1 AI1",
          "control_type": "exam",
          "total_credits": 4.0,
          "final": "IP (25)",
          "nodes": [
            {"name": "Midterm 1", "max_score": 100.0, "percent": 30.0,
             "is_multiple": false, "is_leaf": true, "is_computed": false,
             "is_admin_root": true, "depth_level": 0,
             "grade_date": "2026-10-22", "score": "83.00", "score_pct": 83},
            {"name": "Midterm 2", "max_score": 100.0, "percent": 30.0,
             "is_multiple": false, "is_leaf": true, "is_computed": false,
             "is_admin_root": true, "depth_level": 0,
             "grade_date": null, "score": null, "score_pct": null},
            {"name": "Exam", "max_score": 100.0, "percent": 40.0,
             "is_multiple": false, "is_leaf": true, "is_computed": false,
             "is_admin_root": true, "depth_level": 0,
             "grade_date": null, "score": null, "score_pct": null}
          ]
        },
        {
          "course_name": "EA 101 — Physical Education",
          "teacher": "Safarbekov Osim",
          "section": "For All 1",
          "control_type": "pass",
          "total_credits": 3.0,
          "final": null,
          "nodes": [
            {"name": "Pass/Fail", "max_score": 100.0, "percent": 100.0,
             "is_multiple": false, "is_leaf": true, "is_computed": false,
             "is_admin_root": true, "depth_level": 0,
             "grade_date": null, "score": null, "score_pct": null}
          ]
        },
        {
          "course_name": "MATH 108 — Linear algebra",
          "teacher": "Hasanov Muhammadfiruz",
          "section": "For CS1 AI1",
          "control_type": "exam",
          "total_credits": 3.0,
          "final": "IP (30)",
          "nodes": [
            {"name": "Midterm 1", "max_score": 100.0, "percent": 30.0,
             "is_multiple": false, "is_leaf": true, "is_computed": false,
             "is_admin_root": true, "depth_level": 0,
             "grade_date": null, "score": "100.00", "score_pct": 100},
            {"name": "Midterm 2", "max_score": 100.0, "percent": 30.0,
             "is_multiple": false, "is_leaf": true, "is_computed": false,
             "is_admin_root": true, "depth_level": 0,
             "grade_date": null, "score": null, "score_pct": null},
            {"name": "Exam", "max_score": 100.0, "percent": 40.0,
             "is_multiple": false, "is_leaf": true, "is_computed": false,
             "is_admin_root": true, "depth_level": 0,
             "grade_date": null, "score": null, "score_pct": null}
          ]
        }
      ]
    }
  ]
}
''';

GradeBook _parse(String raw) =>
    PortalGradesParse.parse(jsonDecode(raw) as Object?);

void main() {
  group('the reply the portal really sends', () {
    final GradeBook book = _parse(_reply);

    test('reads one semester, and opens on the active one', () {
      expect(book.available, isTrue);
      expect(book.semesters, hasLength(1));
      expect(book.current?.name, '2026-2027 · 1');
      expect(book.current?.isActive, isTrue);
    });

    test('splits the code off the course name', () {
      final GradeCourse course = book.current!.courses.first;
      expect(course.code, 'CS 105');
      expect(course.title, 'Information technology');
      expect(course.teacher, 'Kholiqov Odina');
      expect(course.credits, 4);
    });

    test('a component carries its weight, its mark and its date', () {
      final GradeNode midterm = book.current!.courses.first.components.first;
      expect(midterm.name, 'Midterm 1');
      expect(midterm.percent, 30);
      expect(midterm.score, 83);
      expect(midterm.scorePct, 83);
      // Local midnight, which is what `Dates.only` makes of every date in
      // this app — the portal sends a day, not an instant.
      expect(midterm.gradedOn, DateTime(2026, 10, 22));
      expect(midterm.isGraded, isTrue);
    });

    test('an unmarked component is null, not zero', () {
      final GradeNode exam = book.current!.courses.first.components.last;
      expect(exam.score, isNull);
      expect(exam.scorePct, isNull);
      expect(exam.isGraded, isFalse);
      // The difference that matters: nothing earned, everything still open.
      expect(exam.earned, 0);
      expect(exam.open, 40);
    });
  });

  group('the arithmetic behind the number on screen', () {
    final GradeCourse cs105 = _parse(_reply).current!.courses.first;

    test('83 on a 30% midterm banks 24.9 points of the course', () {
      expect(cs105.earned, closeTo(24.9, 0.001));
    });

    test('and the portal rounds that to the 25 it sends back', () {
      expect(cs105.finalGrade?.points, 25);
      expect(cs105.finalGrade?.inProgress, isTrue);
      expect(cs105.finalGrade?.letter, isNull);
      // The registry is the authority, so its figure is the one shown.
      expect(cs105.points, 25);
    });

    test('the ceiling is what is banked plus everything unmarked', () {
      // 24.9 + 30 + 40. Losing 5.1 points on one midterm costs them for good.
      expect(cs105.ceiling, closeTo(94.9, 0.001));
      expect(cs105.lost, closeTo(5.1, 0.001));
    });

    test('full marks so far means the ceiling is still 100', () {
      final GradeCourse math = _parse(_reply).current!.courses.last;
      expect(math.earned, 30);
      expect(math.ceiling, 100);
      expect(math.lost, 0);
    });
  });

  group('the shapes that broke the first attempt', () {
    final GradeBook book = _parse(_reply);

    test('a pass/fail course has no final at all, and says so', () {
      final GradeCourse pe = book.current!.courses[1];
      expect(pe.controlType, 'pass');
      expect(pe.isPassFail, isTrue);
      expect(pe.finalRaw, isNull);
      expect(pe.finalGrade, isNull);
      // Nothing is marked, so there is nothing to show — and "0 of 100" for
      // a course that cannot be failed on points would be a lie.
      expect(pe.hasMark, isFalse);
    });

    test('a marked component can arrive with no date', () {
      final GradeNode marked = book.current!.courses.last.components.first;
      expect(marked.scorePct, 100);
      expect(marked.gradedOn, isNull);
    });
  });

  group('the final string', () {
    GradeCourse courseWith(String? raw) => GradeCourse(
      code: 'X 1',
      title: 'X',
      teacher: '',
      section: '',
      controlType: 'exam',
      credits: 1,
      components: const <GradeNode>[],
      finalRaw: raw,
    );

    test('reads a finished course as a letter and a score', () {
      // Never seen on a live account — no course has finished yet — so this
      // is written to the format `api.md` states.
      final FinalGrade? grade = courseWith('B+ (87)').finalGrade;
      expect(grade?.letter, 'B+');
      expect(grade?.points, 87);
      expect(grade?.inProgress, isFalse);
    });

    test('reads a plain letter without a sign', () {
      expect(courseWith('A (95)').finalGrade?.letter, 'A');
    });

    test('anything it does not recognise is left alone', () {
      // Better the portal's own words on screen than a blank where a mark
      // should be.
      expect(courseWith('passed with distinction').finalGrade, isNull);
      expect(courseWith('').finalGrade, isNull);
      expect(courseWith(null).finalGrade, isNull);
    });
  });

  group('the tree behind a nested course', () {
    // No live account has produced one, so this is the worked example from
    // `api.md`: a Quiz and an Exam that together compute Midterm 1.
    List<GradeNode> flat() => <GradeNode>[
      const GradeNode(
        name: 'Quiz',
        maxScore: 100,
        percent: 16.67,
        depth: 1,
        scorePct: 94,
      ),
      const GradeNode(
        name: 'Exam',
        maxScore: 100,
        percent: 83.33,
        depth: 1,
        scorePct: 100,
      ),
      const GradeNode(
        name: 'Midterm 1',
        maxScore: 100,
        percent: 30,
        depth: 0,
        isLeaf: false,
        isComputed: true,
        scorePct: 99,
      ),
      const GradeNode(name: 'Midterm 2', maxScore: 100, percent: 30, depth: 0),
      const GradeNode(name: 'Exam', maxScore: 100, percent: 40, depth: 0),
    ];

    test('post-order becomes three top-level components', () {
      final List<GradeNode> tree = GradeNode.tree(flat());
      expect(tree.map((GradeNode n) => n.name), <String>[
        'Midterm 1',
        'Midterm 2',
        'Exam',
      ]);
    });

    test('the children end up under the parent, in order', () {
      final GradeNode midterm = GradeNode.tree(flat()).first;
      expect(midterm.children.map((GradeNode n) => n.name), <String>[
        'Quiz',
        'Exam',
      ]);
    });

    test('a repeated name does not collapse two components into one', () {
      // "Exam" is both a child of Midterm 1 and a top-level component. A
      // parser that keyed off the name would lose one of them.
      final List<GradeNode> tree = GradeNode.tree(flat());
      expect(tree.last.name, 'Exam');
      expect(tree.last.depth, 0);
      expect(tree.first.children.last.name, 'Exam');
      expect(tree.first.children.last.depth, 1);
    });
  });

  group('which semester of the degree this is', () {
    GradeBook bookOf(List<String> names, {int active = -1}) {
      final int live = active < 0 ? names.length - 1 : active;
      final String rows = <String>[
        for (int i = 0; i < names.length; i++)
          '{"semester_id":${10 + i},"semester_name":"${names[i]}",'
              '"is_active":${i == live},"courses":[]}',
      ].join(',');
      return _parse('{"semesters":[$rows]}');
    }

    test('the name carries the year and the half', () {
      final GradeSemester semester = bookOf(<String>['2026-2027 · 1'])
          .semesters
          .single;
      expect(semester.academicYear, 2026);
      expect(semester.half, 1);
    });

    test('a first year in their first semester is Semester 1', () {
      expect(bookOf(<String>['2026-2027 · 1']).numbering(1), <int>[1]);
    });

    test('a second year in their third is Semester 3, not Semester 1', () {
      // The bug, exactly as it was reported: the portal returns the one
      // semester it holds marks for, it is the first row in the list, and
      // the app called it Semester 1 to a student in their third.
      final GradeBook book = bookOf(<String>['2027-2028 · 1']);
      expect(book.semesters, hasLength(1));
      expect(book.numbering(2), <int>[3]);
    });

    test('a whole degree numbers itself in order', () {
      final GradeBook book = bookOf(<String>[
        '2026-2027 · 1',
        '2026-2027 · 2',
        '2027-2028 · 1',
        '2027-2028 · 2',
      ]);
      expect(book.numbering(2), <int>[1, 2, 3, 4]);
    });

    test('and it is anchored on the active one, not the last', () {
      // A student who has re-enrolled: the registry still lists a semester
      // after the one they are in.
      final GradeBook book = bookOf(<String>[
        '2026-2027 · 1',
        '2026-2027 · 2',
        '2027-2028 · 1',
      ], active: 1);
      expect(book.numbering(1), <int>[1, 2, 3]);
    });

    group('and when it cannot be worked out, it counts from one', () {
      test('no course year on the profile', () {
        expect(bookOf(<String>['2027-2028 · 1']).numbering(null), <int>[1]);
      });

      test('a name the portal writes some other way', () {
        final GradeBook book = bookOf(<String>['Autumn term']);
        expect(book.semesters.single.academicYear, isNull);
        expect(book.numbering(2), <int>[1]);
      });

      test('a semester from before the year they started', () {
        // The active one says first year, and the list holds a semester
        // older than that — a transfer, or a row the registry left behind.
        // It would number to zero, and a degree has no semester zero, so
        // the whole row falls back rather than showing one wrong label.
        final GradeBook book = bookOf(<String>[
          '2025-2026 · 2',
          '2026-2027 · 1',
        ]);
        expect(book.numbering(1), <int>[1, 2]);
      });
    });
  });

  group('replies that are not grades', () {
    test('an empty object is an empty book, not an unavailable one', () {
      // The portal answering with nothing is different from the portal not
      // answering; only the second one is "unavailable".
      final GradeBook book = _parse('{}');
      expect(book.available, isTrue);
      expect(book.isEmpty, isTrue);
      expect(book.current, isNull);
    });

    test('a bare list of semesters still reads', () {
      final GradeBook book = _parse(
        '[{"semester_id": 1, "semester_name": "S1", "is_active": true, '
        '"courses": []}]',
      );
      expect(book.semesters, hasLength(1));
      expect(book.current?.name, 'S1');
    });

    test('a course with no nodes is a course, with nothing in it', () {
      final GradeBook book = _parse(
        '{"semesters":[{"semester_id":1,"semester_name":"S1",'
        '"is_active":true,"courses":[{"course_name":"CS 105 — IT"}]}]}',
      );
      final GradeCourse course = book.current!.courses.single;
      expect(course.code, 'CS 105');
      expect(course.components, isEmpty);
      expect(course.earned, 0);
      expect(course.ceiling, 0);
      expect(course.hasMark, isFalse);
    });
  });
}
