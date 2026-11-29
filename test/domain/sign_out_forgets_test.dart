import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unify/data/cache/marks_cache.dart';
import 'package:unify/data/cache/timetable_cache.dart';
import 'package:unify/data/notification_preferences.dart';
import 'package:unify/data/photo_cache.dart';
import 'package:unify/data/portal/portal_api.dart';
import 'package:unify/data/portal/portal_client.dart';
import 'package:unify/data/portal/portal_credentials.dart';
import 'package:unify/data/portal/portal_grades_parse.dart';
import 'package:unify/data/portal/portal_repository.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/services/marks/mark_alerts.dart';
import 'package:unify/services/marks/mark_check.dart';

import '../support/unify_test_app.dart' show useInMemoryPreferences;

/// What has to be gone from the phone when a student signs out.
///
/// The claim the app makes — in its privacy policy and in the answers sent to
/// App Review — is that signing out erases what it holds. It did not: the
/// timetable and the photograph were cleared and the mark book was not, so a
/// student's courses, teachers and scores stayed in preferences for whoever
/// was handed the phone next.
const String _gradesReply = '''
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
          "control_type": "exam",
          "total_credits": 4.0,
          "final": "IP (25)",
          "nodes": [
            {"name": "Midterm 1", "max_score": 100.0, "percent": 30.0,
             "is_leaf": true, "depth_level": 0,
             "grade_date": "2026-10-22", "score": "83.00", "score_pct": 83}
          ]
        }
      ]
    }
  ]
}
''';

void main() {
  /// A portal that answers grades, and whose token the test can kill.
  ({
    PortalRepository repository,
    PortalApi api,
    MarksCache marks,
    InMemoryPortalCredentials store,
    void Function() expire,
    Map<String, int> calls,
  })
  portal() {
    final InMemoryPortalCredentials store = InMemoryPortalCredentials();
    final Map<String, int> calls = <String, int>{};
    String? live;

    final MockClient client = MockClient((http.Request request) async {
      final String path = request.url.pathSegments
          .where((String segment) => segment.isNotEmpty)
          .last;
      calls[path] = (calls[path] ?? 0) + 1;

      const Map<String, String> json = <String, String>{
        'content-type': 'application/json',
      };

      if (path == 'login') {
        live = 'token-${calls[path]}';
        return http.Response('{"token":"$live"}', 200, headers: json);
      }
      if (live == null || request.headers['Authorization'] != 'Bearer $live') {
        return http.Response('{"detail":"expired"}', 401, headers: json);
      }
      if (path == 'grades') {
        return http.Response(_gradesReply, 200, headers: json);
      }
      return http.Response('{"detail":"not found"}', 404, headers: json);
    });

    final MarksCache marks = MarksCache(SharedPreferencesAsync());
    final PortalApi api = PortalApi(
      PortalClient(
        httpClient: client,
        baseUrl: 'https://portal.dii.tj/api/mobile/',
        apiKey: 'test-key',
      ),
    );
    return (
      repository: PortalRepository(
        api,
        store,
        InMemoryTimetableCache(),
        InMemoryPhotoCache(),
        now: () => DateTime(2026, 11, 27, 9),
        marks: marks,
      ),
      api: api,
      marks: marks,
      store: store,
      expire: () => live = null,
      calls: calls,
    );
  }

  setUp(useInMemoryPreferences);

  group('signing out takes the marks with it', () {
    test('the mark book is cached while they are signed in', () async {
      final ({
        PortalRepository repository,
        PortalApi api,
        MarksCache marks,
        InMemoryPortalCredentials store,
        void Function() expire,
        Map<String, int> calls,
      })
      p = portal();

      await p.repository.signIn(
        username: '26070012',
        password: '26070012',
        staySignedIn: true,
      );
      final GradeBook book = await p.repository.grades();
      expect(book.current?.courses.single.code, 'CS 105');

      // On the disk, which is what makes the Grades tab work on a train.
      expect(await p.marks.readGrades('26070012'), isNotNull);
    });

    test('and it is gone the moment they sign out', () async {
      final ({
        PortalRepository repository,
        PortalApi api,
        MarksCache marks,
        InMemoryPortalCredentials store,
        void Function() expire,
        Map<String, int> calls,
      })
      p = portal();

      await p.repository.signIn(
        username: '26070012',
        password: '26070012',
        staySignedIn: true,
      );
      await p.repository.grades();
      expect(await p.marks.readGrades('26070012'), isNotNull);

      await p.repository.signOut();

      // The whole point: a shared phone must not keep one student's scores
      // for the next one to find.
      expect(await p.marks.readGrades('26070012'), isNull);
      expect(await p.marks.readPlan('26070012'), isNull);
      expect(await p.store.read(), isNull);
    });
  });

  group('and nothing can stop them getting out', () {
    test('a cache that will not clear does not block the sign-out', () async {
      // `HiveTimetableCache.clear` is a box delete, and a box closed under
      // the app throws. It used to take the whole method down with it, so
      // the credentials below were never cleared: the student pressed Sign
      // out, nothing happened, and they were still signed in.
      final InMemoryPortalCredentials store = InMemoryPortalCredentials();
      final PortalRepository repository = PortalRepository(
        PortalApi(
          PortalClient(
            httpClient: MockClient(
              (http.Request request) async => http.Response(
                '{"token":"t"}',
                200,
                headers: const <String, String>{
                  'content-type': 'application/json',
                },
              ),
            ),
            baseUrl: 'https://portal.dii.tj/api/mobile/',
            apiKey: 'test-key',
          ),
        ),
        store,
        _BrokenCache(),
        InMemoryPhotoCache(),
        marks: MarksCache(SharedPreferencesAsync()),
      );

      await store.write(
        const PortalSession(
          student: StudentProfile(username: '26070012'),
          token: 'a-token',
          password: '26070012',
        ),
      );

      await repository.signOut();

      expect(
        await store.read(),
        isNull,
        reason: 'the session is gone, whatever the cache did',
      );
    });
  });

  group('what has already been announced is forgotten too', () {
    test('a cleared record makes the next student a first run', () async {
      final SharedPreferencesAsync prefs = SharedPreferencesAsync();
      final MarksToldStore told = MarksToldStore(prefs);

      // One student's semester, recorded.
      final GradeBook mine = PortalGradesParse.parse(<String, Object?>{
        'semesters': const <Object?>[],
      });
      await told.save(<String>{'CS 105|0|Midterm 1|83'});
      expect(await told.isFirstRun, isFalse);
      expect(mine.isEmpty, isTrue);

      await told.clear();

      // Which is what stops the next person on this phone being told about
      // every mark in their own book at once.
      expect(await told.isFirstRun, isTrue);
      expect(await told.load(), isEmpty);
    });

    test('timetable changes are forgotten on the same terms', () async {
      final ChangesToldStore told = ChangesToldStore(SharedPreferencesAsync());
      await told.save(<String>{'moved|2026-11-27|CS 105'});
      expect(await told.load(), isNotEmpty);

      await told.clear();
      expect(await told.load(), isEmpty);
    });
  });

  group('the background mark check, holding a dead token', () {
    test('signs in again rather than going quiet', () async {
      final ({
        PortalRepository repository,
        PortalApi api,
        MarksCache marks,
        InMemoryPortalCredentials store,
        void Function() expire,
        Map<String, int> calls,
      })
      p = portal();

      // Written by hand rather than by signing in, because signing in warms
      // the photo in the background and that fetch does its own renewing —
      // two renewals racing, which is not what is under test here.
      const PortalSession dead = PortalSession(
        student: StudentProfile(username: '26070012'),
        token: 'a-token-from-last-week',
        password: '26070012',
      );
      await p.store.write(dead);
      final GradeBook? live = await fetchGradeBook(p.api, p.store, dead);

      expect(live?.current?.courses.single.code, 'CS 105');
      expect(
        allMarkKeys(live!),
        contains('CS 105|0|Midterm 1|83'),
        reason: 'and the mark it found is the one it would announce',
      );

      // The fresh token is written back, so the next run does not renew too.
      expect((await p.store.read())!.token, isNot(dead.token));
    });

    test('a session with no password kept cannot renew, and says so', () async {
      final ({
        PortalRepository repository,
        PortalApi api,
        MarksCache marks,
        InMemoryPortalCredentials store,
        void Function() expire,
        Map<String, int> calls,
      })
      p = portal();

      // No password kept: the student turned "Stay signed in" off.
      const PortalSession dead = PortalSession(
        student: StudentProfile(username: '26070012'),
        token: 'a-token-from-last-week',
      );
      await p.store.write(dead);

      expect(dead.canRenew, isFalse);
      expect(await fetchGradeBook(p.api, p.store, dead), isNull);
    });
  });
}

/// A cache whose every operation fails, the way a closed Hive box does.
class _BrokenCache implements TimetableCache {
  @override
  Future<void> clear(String username) async => throw StateError('box closed');

  @override
  Future<StudentSnapshot?> read(String username) async =>
      throw StateError('box closed');

  @override
  Future<StudentSnapshot?> readLatest() async => throw StateError('box closed');

  @override
  Future<void> write(StudentSnapshot snapshot) async =>
      throw StateError('box closed');
}
