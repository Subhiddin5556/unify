import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/code.dart';

void main() {
  group('normalize', () {
    test('uppercases, so typing in lower case is never a failure', () {
      expect(UnifyCode.normalize('demo26'), 'DEMO26');
    });

    test('drops spaces, dashes and punctuation so pasting works', () {
      expect(UnifyCode.normalize('cs-2a 26'), 'CS2A26');
      expect(UnifyCode.normalize('  DEMO 26  '), 'DEMO26');
      expect(UnifyCode.normalize('DEMO-26'), 'DEMO26');
      expect(UnifyCode.normalize('D.E.M.O.2.6'), 'DEMO26');
      expect(UnifyCode.normalize('“DEMO26”'), 'DEMO26');
    });

    test('empty and all-punctuation input normalise to nothing', () {
      expect(UnifyCode.normalize(''), '');
      expect(UnifyCode.normalize('---'), '');
    });

    test('is idempotent', () {
      const String messy = ' demo-26 ';
      expect(
        UnifyCode.normalize(UnifyCode.normalize(messy)),
        UnifyCode.normalize(messy),
      );
    });
  });

  group('shape', () {
    test('a course code is exactly six characters', () {
      expect(UnifyCode.looksLikeCourseCode('DEMO26'), isTrue);
      expect(UnifyCode.looksLikeCourseCode('DEMO2'), isFalse);
      expect(UnifyCode.looksLikeCourseCode('DEMO266'), isFalse);
    });

    test('only a long code is worth checking against the admin hash', () {
      expect(UnifyCode.couldBeAdminCode('DEMO26'), isFalse);
      expect(UnifyCode.couldBeAdminCode('UNIFYADMIN2026'), isTrue);
      // Exactly the minimum counts.
      expect(UnifyCode.couldBeAdminCode('A' * 12), isTrue);
      expect(UnifyCode.couldBeAdminCode('A' * 11), isFalse);
    });
  });

  group('generate', () {
    test('produces six characters from the alphabet', () {
      final Random random = Random(42);
      for (int i = 0; i < 200; i++) {
        final String code = UnifyCode.generate(random);
        expect(code, hasLength(UnifyCode.courseLength));
        for (final int unit in code.codeUnits) {
          expect(
            UnifyCode.alphabet.contains(String.fromCharCode(unit)),
            isTrue,
            reason: 'generated $code',
          );
        }
      }
    });

    test('the alphabet has no look-alike characters', () {
      // A code gets read aloud and copied by hand.
      for (final String banned in <String>['O', '0', 'I', '1', 'L']) {
        expect(
          UnifyCode.alphabet.contains(banned),
          isFalse,
          reason: '$banned is easy to confuse',
        );
      }
    });

    test('a generated code survives normalisation unchanged', () {
      final Random random = Random(7);
      for (int i = 0; i < 50; i++) {
        final String code = UnifyCode.generate(random);
        expect(UnifyCode.normalize(code), code);
      }
    });
  });
}
