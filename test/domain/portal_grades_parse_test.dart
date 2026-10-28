import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_grades_parse.dart';
import 'package:unify/domain/models.dart';

/// The grades call the portal does not have yet.
///
/// An earlier version of this parser was deleted for being a guess at three
/// speculative shapes. This one is written to the contract the app published in
/// `docs/portal-api.md` — these tests *are* that request, and confirming the real
/// endpoint should mean reading this file rather than writing a parser.
void main() {
  test('the shape being asked for', () {
    final Grades grades = PortalGradesParse.parse(
      jsonDecode('''
      {
        "gpa": {"current": 3.72, "cumulative": 3.65, "scale": 4.0},
        "courses": [
          {
            "course": "SS 201 — Culturology",
            "total": 78, "max": 100, "letter": "B+",
            "grades": [
              {"title": "Midterm", "score": 36, "max": 40, "weight": 40},
              {"title": "Final", "score": 42, "max": 60, "weight": 60}
            ]
          }
        ]
      }'''),
    );

    expect(grades.available, isTrue);
    expect(grades.gpa.current, 3.72);
    expect(grades.gpa.cumulative, 3.65);
    expect(grades.gpa.scale, 4.0);

    final CourseGrades course = grades.courses.single;
    expect(course.courseCode, 'SS 201');
    expect(course.courseName, 'Culturology');
    expect(course.percent, 78);
    expect(course.letter, 'B+');
    expect(course.hasBreakdown, isTrue);
    expect(course.entries.first.title, 'Midterm');
    expect(course.entries.first.percent, 90);
    // 40 and 0.4 are the same weight; both end up as a fraction.
    expect(course.entries.first.weight, closeTo(0.4, 0.001));
  });

  test('a flat list of marks is gathered under its subject', () {
    final Grades grades = PortalGradesParse.parse(
      jsonDecode('''
      [
        {"subject": "BIO 203 — Genetics", "type": "Lab 1", "mark": 9, "out_of": 10},
        {"subject": "BIO 203 — Genetics", "type": "Lab 2", "mark": 8, "out_of": 10},
        {"subject": "CHEM 201 — Organic Chemistry", "type": "Midterm", "mark": 17, "out_of": 20}
      ]'''),
    );

    expect(grades.courses, hasLength(2));
    expect(grades.courses.first.courseCode, 'BIO 203');
    expect(grades.courses.first.entries, hasLength(2));
    expect(grades.courses.last.courseCode, 'CHEM 201');
  });

  test('one untitled mark is the subject grade, not an anonymous row', () {
    final Grades grades = PortalGradesParse.parse(
      jsonDecode('[{"course_name": "SS 207 — Ethics", "score": "4,5"}]'),
    );

    final CourseGrades course = grades.courses.single;
    expect(course.hasBreakdown, isFalse);
    // A decimal written the Russian way is still a number.
    expect(course.score, closeTo(4.5, 0.001));
  });

  test('a letter where a number was expected stays a letter', () {
    final Grades grades = PortalGradesParse.parse(
      jsonDecode(
        '[{"course": "PE 101 — Physical Education", "grade": "зачёт"}]',
      ),
    );

    expect(grades.courses.single.letter, 'зачёт');
    expect(grades.courses.single.score, isNull);
    expect(grades.courses.single.isMarked, isTrue);
  });

  test('work set but not marked is shown as unmarked, not as zero', () {
    final Grades grades = PortalGradesParse.parse(
      jsonDecode('''
      [{"course": "BIO 201 — Cell Biology",
        "marks": [{"title": "Final", "score": null, "max": 100}]}]'''),
    );

    expect(grades.courses.single.entries.single.isMarked, isFalse);
    expect(grades.courses.single.entries.single.max, 100);
  });

  test('a GPA sent flat, without its own block', () {
    final Grades grades = PortalGradesParse.parse(
      jsonDecode('{"gpa": 3.1, "scale": 4.0, "courses": []}'),
    );
    expect(grades.gpa.current, 3.1);
    expect(grades.gpa.scale, 4.0);
  });

  test('nothing, or nonsense, is no marks rather than a crash', () {
    expect(PortalGradesParse.parse(null).courses, isEmpty);
    expect(PortalGradesParse.parse('<html>502</html>').courses, isEmpty);
    expect(PortalGradesParse.parse(<Object?>[]).isEmpty, isTrue);
    // Still "available": a reply that could be read and held nothing is not
    // the same as an endpoint that is not there.
    expect(PortalGradesParse.parse(null).available, isTrue);
    expect(Grades.unavailable.available, isFalse);
  });
}
