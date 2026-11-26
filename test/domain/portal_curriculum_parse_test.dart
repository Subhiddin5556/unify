import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_curriculum_parse.dart';
import 'package:unify/domain/models.dart';

/// Abridged from a live reply. One finished course has been added to the
/// real three, because no account seen has one and the finished half of this
/// parser would otherwise never be exercised.
const String _reply = '''
{
  "turn": 1,
  "speciality": "Computer science (2026)",
  "semesters": [
    {
      "semester_num": 1,
      "courses": [
        {"code": "CS 105", "name": "Information technology", "credits": 4.0,
         "control_type": "exam", "grade": "IP", "numeric_score": null,
         "preview_score": 25, "display_score": 25, "gpa_points": null,
         "is_passing": null},
        {"code": "EA 101", "name": "Physical Education", "credits": 3.0,
         "control_type": "pass", "grade": null, "numeric_score": null,
         "preview_score": null, "display_score": null, "gpa_points": null,
         "is_passing": null},
        {"code": "MATH 101", "name": "Mathematical analysis (Calculus)",
         "credits": 5.0, "control_type": "exam", "grade": "IP",
         "numeric_score": null, "preview_score": 4, "display_score": 4,
         "gpa_points": null, "is_passing": null}
      ]
    },
    {
      "semester_num": 2,
      "courses": [
        {"code": "CS 201", "name": "Data structures", "credits": 6.0,
         "control_type": "exam", "grade": "C+", "numeric_score": 70,
         "preview_score": null, "display_score": 70, "gpa_points": 2.33,
         "is_passing": true},
        {"code": "SS 110", "name": "Philosophy", "credits": 2.0,
         "control_type": "exam", "grade": "A", "numeric_score": 95,
         "preview_score": null, "display_score": 95, "gpa_points": 4.0,
         "is_passing": true}
      ]
    }
  ]
}
''';

StudyPlan _parse(String raw) =>
    PortalCurriculumParse.parse(jsonDecode(raw) as Object?);

void main() {
  group('the reply the portal really sends', () {
    final StudyPlan plan = _parse(_reply);

    test('reads the degree and its semesters', () {
      expect(plan.available, isTrue);
      expect(plan.turn, 1);
      expect(plan.speciality, 'Computer science (2026)');
      expect(plan.semesters, hasLength(2));
      expect(plan.semesters.first.number, 1);
    });

    test('an in-progress course shows its running score', () {
      final PlannedCourse cs105 = plan.semesters.first.courses.first;
      expect(cs105.grade, 'IP');
      expect(cs105.inProgress, isTrue);
      expect(cs105.numericScore, isNull);
      expect(cs105.previewScore, 25);
      expect(cs105.displayScore, 25);
      expect(cs105.isFinished, isFalse);
    });

    test('a finished course shows its final one', () {
      final PlannedCourse cs201 = plan.semesters.last.courses.first;
      expect(cs201.grade, 'C+');
      expect(cs201.numericScore, 70);
      expect(cs201.displayScore, 70);
      expect(cs201.gpaPoints, 2.33);
      expect(cs201.isFinished, isTrue);
      expect(cs201.inProgress, isFalse);
    });

    test('a pass/fail course has no grade at all, and no score', () {
      // The live data shows `null` here, not the `"IP"` the document implies.
      final PlannedCourse pe = plan.semesters.first.courses[1];
      expect(pe.grade, isNull);
      expect(pe.displayScore, isNull);
      expect(pe.inProgress, isFalse);
      expect(pe.isFinished, isFalse);
    });

    test('a zero score is a score, not a missing one', () {
      // `Json.integer` answers 0 for null, which would turn "not graded"
      // into "scored nothing" — the one bug this parser was written around.
      final StudyPlan zero = _parse(
        '{"semesters":[{"semester_num":1,"courses":[{"code":"X 1",'
        '"display_score":0,"numeric_score":0,"grade":"F"}]}]}',
      );
      expect(zero.semesters.first.courses.single.displayScore, 0);
    });
  });

  group('the GPA, which no endpoint publishes', () {
    test('is weighted by credits, over finished courses only', () {
      // (2.33 × 6) + (4.0 × 2) = 21.98, over 8 credits = 2.7475.
      // The three in-progress courses, 12 credits of them, are left out: a
      // null gpa_points counted as zero would read as a disaster.
      final Gpa gpa = _parse(_reply).gpa;
      expect(gpa.cumulative, closeTo(2.7475, 0.0001));
      expect(gpa.scale, 4);
    });

    test('is nothing at all when nothing has finished', () {
      final StudyPlan plan = _parse(
        '{"semesters":[{"semester_num":1,"courses":[{"code":"X 1",'
        '"credits":4.0,"grade":"IP","preview_score":25}]}]}',
      );
      expect(plan.gpa.cumulative, isNull);
      expect(plan.gpa.isEmpty, isTrue);
    });

    test('reads a five-point scale off the points themselves', () {
      // Nothing publishes the scale, so it is inferred: above 4 can only be
      // a five-point scale.
      final StudyPlan plan = _parse(
        '{"semesters":[{"semester_num":1,"courses":[{"code":"X 1",'
        '"credits":4.0,"grade":"A","gpa_points":4.7}]}]}',
      );
      expect(plan.gpa.scale, 5);
      expect(plan.gpa.cumulative, closeTo(4.7, 0.0001));
    });

    test("prefers the portal's own figure if it ever sends one", () {
      // It does not today. When it does, the registry's arithmetic wins over
      // ours — a student is judged on theirs.
      final StudyPlan plan = _parse(
        '{"gpa": {"cumulative": 3.11, "scale": 4},'
        '"semesters":[{"semester_num":1,"courses":[{"code":"X 1",'
        '"credits":4.0,"grade":"A","gpa_points":4.0}]}]}',
      );
      expect(plan.portalGpa, 3.11);
      expect(plan.gpa.cumulative, 3.11);
      expect(plan.gpa.scale, 4);
    });
  });

  group('replies that are not a study plan', () {
    test('an empty object is an empty plan, not an unavailable one', () {
      final StudyPlan plan = _parse('{}');
      expect(plan.available, isTrue);
      expect(plan.isEmpty, isTrue);
      expect(plan.turn, isNull);
    });

    test('a bare list of semesters still reads', () {
      final StudyPlan plan = _parse('[{"semester_num": 3, "courses": []}]');
      expect(plan.semesters.single.number, 3);
    });
  });
}
