import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_grades_parse.dart';
import 'package:unify/domain/models.dart';

/// The portal's grades reply is not recorded in api.md yet, so these are the
/// three shapes it realistically is. Whichever one arrives, the Courses screen
/// above the parser is unchanged — and if it turns out to be a fourth, this is
/// the file that says so.
void main() {
  test('one object per subject, with its marks nested', () {
    final List<CourseGrades> grades = PortalGradesParse.parse(
      jsonDecode('''
      {"courses": [
        {"course": "SS 201 — Culturology",
         "total": 78, "max": 100, "letter": "B+",
         "grades": [
           {"title": "Midterm", "score": 36, "max": 40, "weight": 40},
           {"title": "Final", "score": 42, "max": 60, "weight": 60}
         ]}
      ]}'''),
    );

    expect(grades.length, 1);
    final CourseGrades culturology = grades.single;
    expect(culturology.courseCode, 'SS 201');
    expect(culturology.courseName, 'Culturology');
    expect(culturology.percent, 78);
    expect(culturology.letter, 'B+');
    expect(culturology.entries.length, 2);
    expect(culturology.entries.first.title, 'Midterm');
    expect(culturology.entries.first.fraction, closeTo(0.9, 0.001));
    // 40 and 0.4 are the same weight; both end up as a fraction.
    expect(culturology.entries.first.weight, closeTo(0.4, 0.001));
  });

  test('a flat list of marks is gathered under its subject', () {
    final List<CourseGrades> grades = PortalGradesParse.parse(
      jsonDecode('''
      [
        {"subject": "BIO 203 — Genetics", "type": "Lab 1", "mark": 9, "out_of": 10},
        {"subject": "BIO 203 — Genetics", "type": "Lab 2", "mark": 8, "out_of": 10},
        {"subject": "CHEM 201 — Organic Chemistry", "type": "Midterm", "mark": 17, "out_of": 20}
      ]'''),
    );

    expect(grades.length, 2);
    expect(grades.first.courseCode, 'BIO 203');
    expect(grades.first.entries.length, 2);
    expect(grades.first.entries.last.title, 'Lab 2');
    expect(grades.last.courseCode, 'CHEM 201');
  });

  test('a paginated reply is unwrapped', () {
    final List<CourseGrades> grades = PortalGradesParse.parse(
      jsonDecode('''
      {"count": 1, "next": null, "results": [
        {"course_name": "SS 207 — Ethics and Aesthetics", "score": "4,5"}
      ]}'''),
    );
    expect(grades.single.courseName, 'Ethics and Aesthetics');
    // A decimal written the Russian way is still a number.
    expect(grades.single.score, closeTo(4.5, 0.001));
  });

  test('a letter where a number was expected stays a letter', () {
    final List<CourseGrades> grades = PortalGradesParse.parse(
      jsonDecode('''
      [{"course": "PE 101 — Physical Education", "grade": "зачёт"}]'''),
    );
    expect(grades.single.letter, 'зачёт');
    expect(grades.single.score, isNull);
    expect(grades.single.isMarked, isTrue);
  });

  test('work that has been set but not marked is shown as unmarked', () {
    final List<CourseGrades> grades = PortalGradesParse.parse(
      jsonDecode('''
      [{"course": "BIO 201 — Cell Biology",
        "marks": [{"title": "Final", "score": null, "max": 100}]}]'''),
    );
    expect(grades.single.entries.single.isMarked, isFalse);
    expect(grades.single.entries.single.max, 100);
  });

  test('nothing, or nonsense, is no marks rather than a crash', () {
    expect(PortalGradesParse.parse(null), isEmpty);
    expect(PortalGradesParse.parse('<html>502</html>'), isEmpty);
    expect(PortalGradesParse.parse(<Object?>[]), isEmpty);
    expect(PortalGradesParse.parse(<String, Object?>{'detail': 'Not found'}), isEmpty);
  });
}
