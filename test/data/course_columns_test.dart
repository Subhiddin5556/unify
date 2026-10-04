import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The student's course query must ask for exactly what the grant allows.
///
/// Row-level security cannot hide a column, so `join_code` is withheld from
/// students by a column grant instead. PostgREST does not quietly drop a column
/// you may not read — it refuses the whole request with 42501. So `select()`
/// with no arguments, which means `select=*`, failed for every student: the app
/// fell into its offline branch, found an empty cache on a fresh install, and
/// drew Today and Week with nothing in them. Admins never hit it, because the
/// panel reads courses through `admin_courses()`.
///
/// This reads both sides off disk rather than restating them, so adding a
/// column to `courses` and granting it — or forgetting to — fails here.
void main() {
  test('the course select matches the grant in the migration exactly', () {
    final String migration = File(
      'supabase/migrations/20261003000002_security.sql',
    ).readAsStringSync();

    final RegExpMatch? grant = RegExp(
      r'grant\s+select\s*\(([^)]*)\)\s*on\s+public\.courses\s+to\s+authenticated',
      caseSensitive: false,
    ).firstMatch(migration);
    expect(grant, isNotNull, reason: 'the column grant should still be there');

    final Set<String> granted = grant!
        .group(1)!
        .split(',')
        .map((String c) => c.trim())
        .where((String c) => c.isNotEmpty)
        .toSet();

    final String repository = File(
      'lib/data/supabase/supabase_repository.dart',
    ).readAsStringSync();

    final RegExpMatch? selected = RegExp(
      r"_courseColumns\s*=\s*\n?\s*'([^']*)'",
    ).firstMatch(repository);
    expect(selected, isNotNull, reason: '_courseColumns should still exist');

    final Set<String> asked = selected!
        .group(1)!
        .split(',')
        .map((String c) => c.trim())
        .where((String c) => c.isNotEmpty)
        .toSet();

    expect(
      asked.difference(granted),
      isEmpty,
      reason: 'asking for a column students are not granted fails the whole '
          'request with 42501, not just that column',
    );
    expect(
      granted.difference(asked),
      isEmpty,
      reason: 'a newly granted column should be read, or dropped from the grant',
    );
  });

  test('and no student query anywhere names join_code', () {
    // Comments are allowed to discuss it — the one above _courseColumns does,
    // at length. Code is not, which is what this strips down to.
    final String code = File('lib/data/supabase/supabase_repository.dart')
        .readAsStringSync()
        .split('\n')
        .where((String line) => !line.trimLeft().startsWith('//'))
        .join('\n');

    expect(
      code.contains('join_code'),
      isFalse,
      reason: 'readme §11: students can never see a join code, and the column '
          'grant is what enforces it — the client must not ask at all',
    );
  });
}
