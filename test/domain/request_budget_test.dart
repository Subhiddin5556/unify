import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unify/data/cache/timetable_cache.dart';
import 'package:unify/data/missing_endpoints.dart';
import 'package:unify/data/photo_cache.dart';
import 'package:unify/data/portal/portal_api.dart';
import 'package:unify/data/portal/portal_client.dart';
import 'package:unify/data/portal/portal_credentials.dart';
import 'package:unify/data/portal/portal_repository.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/data/sync_policy.dart';
import 'package:unify/domain/models.dart';

import '../support/portal_reply.dart';

/// What the portal is asked for, and how often.
///
/// One phone is not the problem; an intake of them is. The app used to re-ask
/// for the whole semester every time it came back to the foreground, so a
/// student switching between a chat and the timetable through one lecture sent
/// a dozen identical requests — and `grades/` and `updates/`, which do not
/// exist, were asked for on every single launch by every single student.
///
/// Everything below counts requests. A test that passes here is the only
/// evidence that a change has not quietly turned the portal into a
/// load-testing target.
void main() {
  /// A portal that counts what it is asked for.
  ///
  /// [now] is a box the test moves by hand, because every gate in
  /// [SyncPolicy] is about elapsed time and waiting fifteen real minutes is
  /// not a test.
  ({
    PortalRepository repository,
    Map<String, int> calls,
    void Function(Duration) pass,
    void Function(int) breakProfile,
  })
  portal({
    String profileReply = '{"full_name": "Sharipov Abubakr"}',
    int profileStatus = 200,
    int scheduleStatus = 200,
    Map<String, String> headers = const <String, String>{},
  }) {
    final Map<String, int> calls = <String, int>{};
    DateTime now = DateTime(2026, 10, 19, 9);
    int profileAnswers = profileStatus;

    const Map<String, String> json = <String, String>{
      'content-type': 'application/json',
    };

    final MockClient client = MockClient((http.Request request) async {
      final String path = request.url.pathSegments
          .where((String segment) => segment.isNotEmpty)
          .last;
      calls[path] = (calls[path] ?? 0) + 1;

      return switch (path) {
        'login' => http.Response('{"token":"t1"}', 200, headers: json),
        'schedule' => http.Response(
          scheduleStatus == 200 ? kScheduleReply : '{"detail":"no"}',
          scheduleStatus,
          headers: <String, String>{...json, ...headers},
        ),
        'profile' => http.Response(
          profileAnswers == 200 ? profileReply : '{"detail":"no"}',
          profileAnswers,
          headers: json,
        ),
        // No photo, no marks, no announcements: today's portal.
        _ => http.Response('{"detail":"not found"}', 404, headers: json),
      };
    });

    final PortalRepository repository = PortalRepository(
      PortalApi(
        PortalClient(
          httpClient: client,
          baseUrl: 'https://portal.dii.tj/api/mobile/',
          apiKey: 'test-key',
        ),
      ),
      InMemoryPortalCredentials(
        const PortalSession(
          student: StudentProfile(username: '210145'),
          token: 't1',
          password: 'hunter2',
        ),
      ),
      InMemoryTimetableCache(),
      InMemoryPhotoCache(),
      now: () => now,
      missing: InMemoryMissingEndpoints(),
    );

    return (
      repository: repository,
      calls: calls,
      pass: (Duration time) => now = now.add(time),
      breakProfile: (int status) => profileAnswers = status,
    );
  }

  group('opening and resuming the app', () {
    test('a fresh semester is not asked for again', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      expect(await p.repository.sync(), isA<Synced>());
      expect(p.calls['schedule'], 1);

      // Four resumes inside one lecture.
      p.pass(const Duration(minutes: 1));
      await p.repository.sync();
      p.pass(const Duration(minutes: 2));
      await p.repository.sync();
      p.pass(const Duration(minutes: 5));
      await p.repository.sync();

      expect(
        p.calls['schedule'],
        1,
        reason: 'the portal already said what it would say',
      );
    });

    test('a stale one is', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      await p.repository.sync();
      p.pass(SyncPolicy.freshFor + const Duration(minutes: 1));
      await p.repository.sync();

      expect(p.calls['schedule'], 2);
    });

    test('a gated sync still answers with the semester', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      await p.repository.sync();
      p.pass(const Duration(minutes: 1));

      final SyncOutcome again = await p.repository.sync();
      expect(again, isA<Synced>());
      expect(
        (again as Synced).snapshot.data.dated,
        isNotEmpty,
        reason: 'a screen asking for the timetable must not get an empty one',
      );
    });
  });

  group('a pull-to-refresh', () {
    test('always reaches the portal', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      await p.repository.sync();
      p.pass(const Duration(minutes: 1));
      await p.repository.sync(force: true);

      expect(
        p.calls['schedule'],
        2,
        reason: 'somebody is holding the phone and asking',
      );
    });

    test('but not three times in five seconds', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      await p.repository.sync(force: true);
      p.pass(const Duration(seconds: 2));
      await p.repository.sync(force: true);
      p.pass(const Duration(seconds: 2));
      await p.repository.sync(force: true);

      expect(p.calls['schedule'], 1, reason: 'that is impatience, not news');
    });
  });

  group('two syncs at once', () {
    test('are one request', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      // Two screens mounting in the same frame.
      await Future.wait<SyncOutcome>(<Future<SyncOutcome>>[
        p.repository.sync(),
        p.repository.sync(),
      ]);

      expect(p.calls['schedule'], 1);
    });

    test('a pull is not answered by a sync that never sent anything', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      await p.repository.sync();
      p.pass(const Duration(minutes: 1));
      expect(p.calls['schedule'], 1);

      // A resume starts a sync that is about to decide the cache is fresh
      // enough, and a pull lands on top of it before it has finished deciding.
      await Future.wait<SyncOutcome>(<Future<SyncOutcome>>[
        p.repository.sync(),
        p.repository.sync(force: true),
      ]);

      expect(
        p.calls['schedule'],
        2,
        reason: 'the pull has to reach the portal on its own account',
      );
    });
  });

  group('a portal that cannot answer', () {
    test('is left alone, and the cache stands', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(scheduleStatus: 503);

      expect(await p.repository.sync(), isA<SyncOffline>());
      p.pass(const Duration(seconds: 20));
      expect(await p.repository.sync(), isA<SyncOffline>());
      p.pass(const Duration(seconds: 20));
      await p.repository.sync();

      expect(
        p.calls['schedule'],
        1,
        reason: 'a portal having a bad afternoon is not held under by phones',
      );

      p.pass(SyncPolicy.firstBackoff);
      await p.repository.sync();
      expect(p.calls['schedule'], 2, reason: 'and is tried again afterwards');
    });

    test('is believed when it says how long to wait', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(
        scheduleStatus: 429,
        headers: const <String, String>{'retry-after': '600'},
      );

      await p.repository.sync();
      // Past the app's own first backoff, nowhere near the ten minutes the
      // portal asked for.
      p.pass(const Duration(minutes: 5));
      await p.repository.sync();

      expect(
        p.calls['schedule'],
        1,
        reason: 'Retry-After is better information than any guess this app has',
      );

      p.pass(const Duration(minutes: 6));
      await p.repository.sync();
      expect(p.calls['schedule'], 2);
    });

    test('is still reached by a pull', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(scheduleStatus: 503);

      await p.repository.sync();
      p.pass(const Duration(seconds: 20));
      await p.repository.sync(force: true);

      expect(
        p.calls['schedule'],
        2,
        reason: 'a student watching "Offline" is allowed to try',
      );
    });
  });

  group('a call the portal does not have', () {
    test('is asked for once a day, not once a launch', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      expect(await p.repository.grades(), GradeBook.unavailable);
      expect(await p.repository.announcements(), Announcements.unavailable);
      expect(p.calls['grades'], 1);
      expect(p.calls['updates'], 1);

      // Three more launches that day.
      for (int i = 0; i < 3; i++) {
        p.pass(const Duration(hours: 2));
        expect(await p.repository.grades(), GradeBook.unavailable);
        expect(await p.repository.announcements(), Announcements.unavailable);
      }
      expect(p.calls['grades'], 1);
      expect(p.calls['updates'], 1);

      p.pass(SyncPolicy.probeMissingEvery);
      await p.repository.grades();
      await p.repository.announcements();
      expect(
        p.calls['grades'],
        2,
        reason: 'the morning after the portal ships it, every phone finds it',
      );
      expect(p.calls['updates'], 2);
    });

    test(
      'an account with no photograph is not asked about every launch',
      () async {
        final ({
          PortalRepository repository,
          Map<String, int> calls,
          void Function(Duration) pass,
          void Function(int) breakProfile,
        })
        p = portal();

        expect(await p.repository.photo(), isNull);
        p.pass(const Duration(hours: 1));
        expect(await p.repository.photo(), isNull);

        expect(p.calls['photo'], 1);
      },
    );

    test(
      'two callers asking for the photo at once ask the portal once',
      () async {
        final ({
          PortalRepository repository,
          Map<String, int> calls,
          void Function(Duration) pass,
          void Function(int) breakProfile,
        })
        p = portal();

        await Future.wait<Object?>(<Future<Object?>>[
          p.repository.photo(),
          p.repository.photo(),
        ]);

        expect(p.calls['photo'], 1);
      },
    );
  });

  group('the student\'s own details', () {
    test('arrive from profile/, and are not re-asked every sync', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal();

      final SyncOutcome first = await p.repository.sync();
      expect(
        (first as Synced).snapshot.student.displayName,
        'Sharipov Abubakr',
        reason: 'a student code is not a name',
      );
      expect(p.calls['profile'], 1);

      p.pass(SyncPolicy.freshFor + const Duration(minutes: 1));
      await p.repository.sync();
      expect(p.calls['schedule'], 2);
      expect(
        p.calls['profile'],
        1,
        reason: 'a name does not change between two lessons',
      );

      p.pass(SyncPolicy.detailsFreshFor);
      await p.repository.sync();
      expect(p.calls['profile'], 2);
    });

    test('carry the absence hours the dean\'s office counts', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(
        profileReply:
            '{"full_name": "Sharipov Abubakr", "absence_hours": 30, '
            '"absence_limit": 36}',
      );

      final Synced synced = await p.repository.sync() as Synced;
      expect(synced.snapshot.data.absenceHours, 30);
      expect(synced.snapshot.data.absenceLimit, 36);
    });

    test('are remembered between syncs that did not ask', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(
        profileReply: '{"fio": "Sharipov Abubakr", "absence_hours": 30}',
      );

      await p.repository.sync();
      p.pass(SyncPolicy.freshFor + const Duration(minutes: 1));
      final Synced again = await p.repository.sync() as Synced;

      expect(again.snapshot.student.displayName, 'Sharipov Abubakr');
      expect(
        again.snapshot.data.absenceHours,
        30,
        reason: 'the card must not flicker back to counting lessons',
      );
    });

    test('a portal without the call costs one request a day', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(profileStatus: 404);

      final Synced synced = await p.repository.sync() as Synced;
      expect(
        synced.snapshot.student.displayName,
        '210145',
        reason: 'nothing is invented: the code they signed in with stands',
      );

      p.pass(SyncPolicy.freshFor + const Duration(minutes: 1));
      await p.repository.sync();
      expect(p.calls['schedule'], 2);
      expect(p.calls['profile'], 1);
    });

    test('a figure already known survives a profile call that fails', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(profileReply: '{"absence_hours": 30, "absence_limit": 36}');

      await p.repository.sync();

      // Two hours later, on a connection that drops `profile/` halfway
      // through the sync.
      p.breakProfile(500);
      p.pass(SyncPolicy.detailsFreshFor);
      final Synced again = await p.repository.sync() as Synced;

      expect(p.calls['profile'], 2, reason: 'it was due, so it was asked for');
      expect(
        again.snapshot.data.absenceHours,
        30,
        reason: 'the card must not drop back to counting lessons',
      );
      expect(again.snapshot.data.absenceLimit, 36);
    });

    test('a profile that cannot be reached never costs a session', () async {
      final ({
        PortalRepository repository,
        Map<String, int> calls,
        void Function(Duration) pass,
        void Function(int) breakProfile,
      })
      p = portal(profileStatus: 500);

      expect(
        await p.repository.sync(),
        isA<Synced>(),
        reason: 'the timetable is what they opened the app for',
      );
    });
  });
}
