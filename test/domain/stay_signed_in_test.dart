import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unify/data/cache/timetable_cache.dart';
import 'package:unify/data/photo_cache.dart';
import 'package:unify/data/portal/portal_api.dart';
import 'package:unify/data/portal/portal_client.dart';
import 'package:unify/data/portal/portal_credentials.dart';
import 'package:unify/data/portal/portal_repository.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/domain/models.dart';

import '../support/portal_reply.dart';

/// Staying signed in, which is the whole of "the app is stable".
///
/// The portal expires bearer tokens on its own schedule and has no refresh
/// call, so before this the app could only ask the student to sign in again —
/// every few days, which is what "it isn't stable" turned out to mean. The
/// password kept behind the "Stay signed in" switch is what makes a dead token
/// recoverable, and everything below is about that recovery happening exactly
/// once, quietly, and only when it should.
void main() {
  /// A portal whose tokens die when the test says so.
  ///
  /// It accepts exactly one token at a time — the last one it issued — and
  /// `expire()` kills it, which is the state a student relaunching after a few
  /// days is in. Each login hands out the next token in [tokens].
  ///
  /// Counting what went out is half the point: a renewal that fires four times
  /// on one launch would look perfectly correct from the screen and show up in
  /// the portal's log as exactly the burst this side promised never to send.
  ({
    PortalRepository repository,
    InMemoryPortalCredentials store,
    void Function() expire,
  })
  portal({required List<String> tokens, required Map<String, int> calls}) {
    final InMemoryPortalCredentials store = InMemoryPortalCredentials();
    int issued = 0;
    String? live;

    final MockClient client = MockClient((http.Request request) async {
      // The portal's paths all end in a slash, which leaves pathSegments with
      // an empty one on the end.
      final String path = request.url.pathSegments
          .where((String segment) => segment.isNotEmpty)
          .last;
      calls[path] = (calls[path] ?? 0) + 1;

      const Map<String, String> json = <String, String>{
        'content-type': 'application/json',
      };

      if (path == 'login') {
        live = tokens[issued.clamp(0, tokens.length - 1)];
        issued++;
        return http.Response('{"token":"$live"}', 200, headers: json);
      }

      // Everything else needs the token the portal still recognises.
      if (live == null || request.headers['Authorization'] != 'Bearer $live') {
        return http.Response('{"detail":"expired"}', 401, headers: json);
      }
      if (path == 'schedule') {
        return http.Response(kScheduleReply, 200, headers: json);
      }
      // No photo, no marks, no announcements. All three are ordinary states.
      return http.Response('{"detail":"not found"}', 404, headers: json);
    });

    return (
      repository: PortalRepository(
        PortalApi(
          PortalClient(
            httpClient: client,
            baseUrl: 'https://portal.dii.tj/api/mobile/',
            apiKey: 'test-key',
          ),
        ),
        store,
        InMemoryTimetableCache(),
        InMemoryPhotoCache(),
        now: () => DateTime(2026, 10, 19, 9),
      ),
      store: store,
      expire: () => live = null,
    );
  }

  test(
    'staying signed in keeps the password, and not staying does not',
    () async {
      final Map<String, int> calls = <String, int>{};
      final ({
        PortalRepository repository,
        InMemoryPortalCredentials store,
        void Function() expire,
      })
      kept = portal(tokens: <String>['t1'], calls: calls);

      await kept.repository.signIn(
        username: '210145',
        password: 'hunter2',
        staySignedIn: true,
      );
      expect(
        (await kept.store.read())!.password,
        'hunter2',
        reason: 'the renewal has nothing to send without it',
      );
      expect((await kept.store.read())!.canRenew, isTrue);

      final ({
        PortalRepository repository,
        InMemoryPortalCredentials store,
        void Function() expire,
      })
      not = portal(tokens: <String>['t1'], calls: <String, int>{});

      await not.repository.signIn(
        username: '210145',
        password: 'hunter2',
        staySignedIn: false,
      );
      expect(
        (await not.store.read())!.password,
        isNull,
        reason: 'turning the switch off has to actually not store it',
      );
      expect((await not.store.read())!.canRenew, isFalse);
    },
  );

  test(
    'an expired token is replaced without anyone being signed out',
    () async {
      final Map<String, int> calls = <String, int>{};
      final ({
        PortalRepository repository,
        InMemoryPortalCredentials store,
        void Function() expire,
      })
      p = portal(tokens: <String>['t1', 't2'], calls: calls);

      await p.repository.signIn(
        username: '210145',
        password: 'hunter2',
        staySignedIn: true,
      );
      // The token in the keystore is now dead — exactly the state a student
      // relaunching after a few days is in.
      p.expire();
      calls.clear();

      final SyncOutcome outcome = await p.repository.sync();

      expect(
        outcome,
        isA<Synced>(),
        reason:
            'the semester must arrive, not a trip back to the sign-in screen',
      );
      expect(calls['login'], 1, reason: 'one renewal, not a retry loop');
      expect(
        calls['schedule'],
        2,
        reason: 'the 401, then the same call again with the fresh token',
      );
      expect(
        (await p.store.read())?.token,
        't2',
        reason:
            'a renewal that does not store its token renews again next launch',
      );
      expect(
        (await p.store.read())?.password,
        'hunter2',
        reason: 'and it must still be able to renew the time after that',
      );
    },
  );

  test('four calls at once share one renewal', () async {
    final Map<String, int> calls = <String, int>{};
    final ({
      PortalRepository repository,
      InMemoryPortalCredentials store,
      void Function() expire,
    })
    p = portal(tokens: <String>['t1', 't2'], calls: calls);

    await p.repository.signIn(
      username: '210145',
      password: 'hunter2',
      staySignedIn: true,
    );
    calls.clear();

    p.expire();

    // What a cold start actually does: the semester, the marks, the
    // announcements and the photo, all asked for at once, all with a dead
    // token in hand.
    await Future.wait<Object?>(<Future<Object?>>[
      p.repository.sync(),
      p.repository.grades(),
      p.repository.announcements(),
      p.repository.photo(),
    ]);

    expect(
      calls['login'],
      1,
      reason:
          'four separate logins from one launch is the burst this side '
          'promised never to send',
    );
  });

  test('a password the portal now refuses ends the session', () async {
    final Map<String, int> calls = <String, int>{};
    final InMemoryPortalCredentials store = InMemoryPortalCredentials();

    // Signed in a while ago, with a token the portal has since expired and a
    // password that has since been changed on the portal's own website.
    await store.write(
      const PortalSession(
        student: StudentProfile(username: '210145'),
        token: 'dead',
        password: 'the-old-one',
      ),
    );

    final MockClient client = MockClient((http.Request request) async {
      final String path = request.url.pathSegments
          .where((String segment) => segment.isNotEmpty)
          .last;
      calls[path] = (calls[path] ?? 0) + 1;
      return http.Response(
        '{"detail":"no"}',
        401,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });

    final PortalRepository repository = PortalRepository(
      PortalApi(
        PortalClient(
          httpClient: client,
          baseUrl: 'https://portal.dii.tj/api/mobile/',
          apiKey: 'test-key',
        ),
      ),
      store,
      InMemoryTimetableCache(),
      InMemoryPhotoCache(),
      now: () => DateTime(2026, 10, 19, 9),
    );

    expect(await repository.sync(), isA<SyncSignedOut>());
    expect(
      await store.read(),
      isNull,
      reason: 'a session the portal will not renew is not worth keeping',
    );
    expect(
      calls['login'],
      1,
      reason: 'a refused password is not worth sending a third time',
    );
  });

  test(
    'without a kept password, an expired token still ends the session',
    () async {
      final Map<String, int> calls = <String, int>{};
      final ({
        PortalRepository repository,
        InMemoryPortalCredentials store,
        void Function() expire,
      })
      p = portal(tokens: <String>['t1', 't2'], calls: calls);

      await p.repository.signIn(
        username: '210145',
        password: 'hunter2',
        staySignedIn: false,
      );
      p.expire();
      calls.clear();

      expect(await p.repository.sync(), isA<SyncSignedOut>());
      expect(
        calls['login'],
        isNull,
        reason: 'there is no password to try, so nothing should be sent',
      );
      expect(await p.store.read(), isNull);
    },
  );

  test('being offline never costs a session', () async {
    final InMemoryPortalCredentials store = InMemoryPortalCredentials();
    await store.write(
      const PortalSession(
        student: StudentProfile(username: '210145'),
        token: 'fine',
        password: 'hunter2',
      ),
    );

    final PortalRepository repository = PortalRepository(
      PortalApi(
        PortalClient(
          httpClient: MockClient(
            (http.Request request) async =>
                http.Response('upstream is down', 503),
          ),
          baseUrl: 'https://portal.dii.tj/api/mobile/',
          apiKey: 'test-key',
        ),
      ),
      store,
      InMemoryTimetableCache(),
      InMemoryPhotoCache(),
      now: () => DateTime(2026, 10, 19, 9),
    );

    expect(await repository.sync(), isA<SyncOffline>());
    expect(
      (await store.read())?.token,
      'fine',
      reason: 'a portal that is down has not refused anybody',
    );
  });
}
