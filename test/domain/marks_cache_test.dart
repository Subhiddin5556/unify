import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unify/data/cache/marks_cache.dart';
import 'package:unify/data/portal/portal_grades_parse.dart';
import 'package:unify/domain/models.dart';

import '../support/unify_test_app.dart' show useInMemoryPreferences;

/// Two courses, one of them marked.
const Map<String, Object?> _reply = <String, Object?>{
  'semesters': <Object?>[
    <String, Object?>{
      'semester_id': 17,
      'semester_name': '2026-2027 · 1',
      'is_active': true,
      'courses': <Object?>[
        <String, Object?>{
          'course_name': 'CS 105 — Information technology',
          'teacher': 'Kholiqov Odina',
          'control_type': 'exam',
          'total_credits': 4.0,
          'final': 'IP (25)',
          'nodes': <Object?>[
            <String, Object?>{
              'name': 'Midterm 1',
              'max_score': 100.0,
              'percent': 30.0,
              'depth_level': 0,
              'is_leaf': true,
              'grade_date': '2026-10-22',
              'score': '83.00',
              'score_pct': 83,
            },
            <String, Object?>{
              'name': 'Exam',
              'max_score': 100.0,
              'percent': 70.0,
              'depth_level': 0,
              'is_leaf': true,
              'score': null,
              'score_pct': null,
            },
          ],
        },
      ],
    },
  ],
};

void main() {
  late MarksCache cache;

  setUp(() {
    useInMemoryPreferences();
    cache = MarksCache(SharedPreferencesAsync());
  });

  group('keeping the last reply', () {
    test('nothing is cached before anything is written', () async {
      expect(await cache.readGrades('26070012'), isNull);
      expect(await cache.readPlan('26070012'), isNull);
    });

    test(
      'what goes in comes back out, and the parser still reads it',
      () async {
        await cache.writeGrades('26070012', _reply);

        final CachedReply? cached = await cache.readGrades('26070012');
        expect(cached, isNotNull);

        // The point of storing the portal's own JSON: the same parser reads
        // it, so there is no second format to keep in step.
        final GradeBook book = PortalGradesParse.parse(cached!.reply);
        expect(book.current?.courses.single.code, 'CS 105');
        expect(book.current?.courses.single.earned, closeTo(24.9, 0.001));
      },
    );

    test('it remembers when it was written', () async {
      final DateTime before = DateTime.now();
      await cache.writeGrades('26070012', _reply);
      final CachedReply? cached = await cache.readGrades('26070012');

      expect(cached?.at, isNotNull);
      expect(
        cached!.at!.isBefore(before.subtract(const Duration(seconds: 2))),
        isFalse,
      );
    });

    test('a second write replaces the first', () async {
      await cache.writeGrades('26070012', _reply);
      await cache.writeGrades('26070012', <String, Object?>{
        'semesters': <Object?>[],
      });

      final CachedReply? cached = await cache.readGrades('26070012');
      expect(PortalGradesParse.parse(cached!.reply).isEmpty, isTrue);
    });

    test('a null reply writes nothing rather than a null', () async {
      await cache.writeGrades('26070012', _reply);
      await cache.writeGrades('26070012', null);

      // The second call is what happens when the portal answered with
      // something unreadable. It must not wipe marks that were good.
      final CachedReply? cached = await cache.readGrades('26070012');
      expect(PortalGradesParse.parse(cached!.reply).isEmpty, isFalse);
    });
  });

  group('one phone, two students', () {
    test('marks are kept apart by student code', () async {
      await cache.writeGrades('26070012', _reply);

      // A shared phone must never show one student the other's marks.
      expect(await cache.readGrades('260311026'), isNull);
      expect(await cache.readGrades('26070012'), isNotNull);
    });

    test('clearing one leaves the other alone', () async {
      await cache.writeGrades('26070012', _reply);
      await cache.writeGrades('260311026', _reply);

      await cache.clear('26070012');

      expect(await cache.readGrades('26070012'), isNull);
      expect(await cache.readGrades('260311026'), isNotNull);
    });

    test('clearing takes the plan with it', () async {
      await cache.writeGrades('26070012', _reply);
      await cache.writePlan('26070012', <String, Object?>{'turn': 1});

      await cache.clear('26070012');

      expect(await cache.readGrades('26070012'), isNull);
      expect(await cache.readPlan('26070012'), isNull);
    });
  });

  group('the marks and the plan do not overwrite each other', () {
    test('they are separate keys', () async {
      await cache.writeGrades('26070012', _reply);
      await cache.writePlan('26070012', <String, Object?>{
        'turn': 1,
        'speciality': 'Computer science (2026)',
      });

      expect(
        PortalGradesParse.parse((await cache.readGrades('26070012'))!.reply)
            .isEmpty,
        isFalse,
      );
      final CachedReply? plan = await cache.readPlan('26070012');
      expect((plan!.reply! as Map<String, Object?>)['turn'], 1);
    });
  });
}
