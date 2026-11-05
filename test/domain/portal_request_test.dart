import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unify/app/config.dart';
import 'package:unify/data/portal/portal_api.dart';
import 'package:unify/data/portal/portal_client.dart';

/// What actually goes out on the wire.
///
/// "Login is broken" is not answerable by reading a constant: the URL is
/// assembled from a base and a path by `Uri.resolve`, and the headers are
/// assembled per request. These tests capture a real request and assert the
/// finished strings, so the answer to "where is it going" is checked by the
/// build rather than reasoned about.
void main() {
  late http.Request sent;

  // A made-up key on purpose. What these tests prove is that the header is
  // built and sent at all, which any value demonstrates — and the real key
  // belongs in env/portal.json and nowhere a commit can reach.
  PortalApi apiReturning(
    String body, {
    int status = 200,
    String base = 'https://portal.dii.tj/api/mobile/',
    String key = 'test-api-key',
  }) => PortalApi(
    PortalClient(
      baseUrl: base,
      apiKey: key,
      httpClient: MockClient((http.Request request) async {
        sent = request;
        return http.Response(
          body,
          status,
          headers: <String, String>{'content-type': 'application/json'},
        );
      }),
    ),
  );

  group('signing in', () {
    test('goes to exactly https://portal.dii.tj/api/mobile/login/', () async {
      await apiReturning('{"token":"abc"}')
          .signIn(username: '210145', password: 'hunter2');

      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://portal.dii.tj/api/mobile/login/');
    });

    test('carries the API key, and JSON', () async {
      await apiReturning('{"token":"abc"}')
          .signIn(username: '210145', password: 'hunter2');

      expect(sent.headers['X-API-Key'], 'test-api-key');
      expect(sent.headers['Content-Type'], contains('application/json'));
      // Not signed in yet, so there is nothing to bear.
      expect(sent.headers.containsKey('Authorization'), isFalse);
    });

    test('sends student_code and password, and nothing else', () async {
      await apiReturning('{"token":"abc"}')
          .signIn(username: '210145', password: 'hunter2');

      // Not student_id. The portal refuses that outright: "student_code (real)
      // or student_code_proto (prototype) is required".
      expect(jsonDecode(sent.body), <String, Object?>{
        'student_code': '210145',
        'password': 'hunter2',
      });
    });

    test('trims a student ID someone typed with a space on the end', () async {
      await apiReturning('{"token":"abc"}')
          .signIn(username: '  210145 ', password: 'hunter2');

      expect(
        (jsonDecode(sent.body) as Map<String, Object?>)['student_code'],
        '210145',
      );
    });

    test('a base URL with no trailing slash loses /mobile — so it has one', () {
      // Uri.resolve is relative: without the slash, "login/" replaces the last
      // segment instead of being appended. This is the whole reason the base
      // URL in env/portal.json and the default in UnifyConfig both end in one.
      expect(
        Uri.parse('https://portal.dii.tj/api/mobile')
            .resolve('login/')
            .toString(),
        'https://portal.dii.tj/api/login/',
      );
      expect(
        Uri.parse('https://portal.dii.tj/api/mobile/')
            .resolve('login/')
            .toString(),
        'https://portal.dii.tj/api/mobile/login/',
      );
    });
  });

  group('the other two calls', () {
    test('the schedule carries the bearer token', () async {
      await apiReturning('{"entries":[],"no_data":true}').schedule('TOKEN123');

      expect(sent.method, 'GET');
      expect(sent.url.toString(), 'https://portal.dii.tj/api/mobile/schedule/');
      expect(sent.headers['Authorization'], 'Bearer TOKEN123');
      expect(sent.headers['X-API-Key'], 'test-api-key');
    });

    test('the photo asks for an image', () async {
      await apiReturning('').photo('TOKEN123');

      expect(sent.url.toString(), 'https://portal.dii.tj/api/mobile/photo/');
      expect(sent.headers['Accept'], contains('image/jpeg'));
    });
  });

  group('how many times one tap sends', () {
    test('a reply is never sent again, whatever it said', () async {
      // The portal's own log showed eight identical POSTs from one tap. A
      // reply — 400, 401, anything — is an answer: asking the same wrong
      // question again only wastes it.
      for (final int status in <int>[200, 400, 401, 403, 404, 429, 500]) {
        int calls = 0;
        final PortalApi api = PortalApi(
          PortalClient(
            baseUrl: 'https://portal.dii.tj/api/mobile/',
            apiKey: 'test-api-key',
            httpClient: MockClient((http.Request request) async {
              calls++;
              return http.Response('{"token":"abc"}', status);
            }),
          ),
        );
        try {
          await api.signIn(username: '210145', password: 'hunter2');
        } on PortalFailure {
          // The point of this test is the count, not the outcome.
        }
        expect(calls, 1, reason: 'status $status was sent $calls times');
      }
    });

    test(
      'a connection that never answered is tried once more, then given up',
      () async {
        int calls = 0;
        final PortalApi api = PortalApi(
          PortalClient(
            baseUrl: 'https://portal.dii.tj/api/mobile/',
            apiKey: 'test-api-key',
            httpClient: MockClient((http.Request request) async {
              calls++;
              throw const SocketException('Connection refused');
            }),
          ),
        );

        await expectLater(
          api.signIn(username: '210145', password: 'hunter2'),
          throwsA(isA<PortalUnavailable>()),
        );
        expect(calls, 2, reason: 'two attempts, so one retry — and no more');
      },
    );

    test('a timeout is not sent again — that is twice the wait', () async {
      // The difference between a tap that fails and a tap that hangs. A
      // refused socket comes back instantly, so retrying costs nothing; a
      // timeout has already spent the whole budget, and sending it again only
      // doubles how long a student watches a spinner to learn the same thing.
      // With the sign-in budget that was a full minute of nothing.
      int calls = 0;
      final PortalApi api = PortalApi(
        PortalClient(
          baseUrl: 'https://portal.dii.tj/api/mobile/',
          apiKey: 'test-api-key',
          signInTimeout: const Duration(milliseconds: 40),
          httpClient: MockClient((http.Request request) async {
            calls++;
            await Future<void>.delayed(const Duration(seconds: 5));
            return http.Response('{"token":"abc"}', 200);
          }),
        ),
      );

      await expectLater(
        api.signIn(username: '210145', password: 'hunter2'),
        throwsA(isA<PortalUnavailable>()),
      );
      expect(calls, 1, reason: 'one wait, not two');
    });

    test('signing in waits longer than everything else does', () async {
      // Signing in is the process's first connection, so it pays for a cold
      // DNS lookup and a cold TLS handshake before the request is even sent.
      // Measured against this portal: 22 seconds on a first attempt, 0.76 for
      // the same request a moment later — so a 15-second budget gave up on a
      // handshake that was still going, and said "No connection" about a
      // portal that was answering fine.
      //
      // The two budgets are tiny here so the test is quick; what it checks is
      // that the login call gets the larger one and the rest do not.
      PortalApi slowBy(Duration delay) => PortalApi(
        PortalClient(
          baseUrl: 'https://portal.dii.tj/api/mobile/',
          apiKey: 'test-api-key',
          timeout: const Duration(milliseconds: 20),
          signInTimeout: const Duration(seconds: 5),
          httpClient: MockClient((http.Request request) async {
            await Future<void>.delayed(delay);
            return http.Response(
              '{"token":"abc","entries":[],"no_data":true}',
              200,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }),
        ),
      );

      final ({String token, Object profile}) signedIn = await slowBy(
        const Duration(milliseconds: 300),
      ).signIn(username: '210145', password: 'hunter2');
      expect(
        signedIn.token,
        'abc',
        reason: 'a handshake slower than the ordinary budget must still land',
      );

      // And the shorter budget still applies to a call that has a cache behind
      // it, which is the whole reason it is short.
      await expectLater(
        slowBy(const Duration(milliseconds: 300)).schedule('TOKEN123'),
        throwsA(isA<PortalUnavailable>()),
      );
    });

    test('a connection that answers on the second go succeeds', () async {
      int calls = 0;
      final PortalApi api = PortalApi(
        PortalClient(
          baseUrl: 'https://portal.dii.tj/api/mobile/',
          apiKey: 'test-api-key',
          httpClient: MockClient((http.Request request) async {
            calls++;
            if (calls == 1) {
              throw const SocketException('Network is unreachable');
            }
            return http.Response('{"token":"abc"}', 200);
          }),
        ),
      );

      final ({String token, Object profile}) result = await api.signIn(
        username: '210145',
        password: 'hunter2',
      );
      expect(result.token, 'abc');
      expect(calls, 2);
    });
  });

  group('what a failure is told apart as', () {
    test('401 is wrong details', () async {
      await expectLater(
        apiReturning(
          '{"detail":"no"}',
          status: 401,
        ).signIn(username: '210145', password: 'wrong'),
        throwsA(isA<PortalUnauthorized>()),
      );
    });

    test('403 is the app\'s key, not the student', () async {
      await expectLater(
        apiReturning(
          '{"detail":"bad key"}',
          status: 403,
        ).signIn(username: '210145', password: 'hunter2'),
        throwsA(isA<PortalKeyRejected>()),
      );
    });

    test(
      '400 with the portal\'s complaint is a bad reply, not a bad password',
      () async {
        // This is what a wrong field name looked like: the portal answering
        // "student_code (real) or student_code_proto (prototype) is required".
        // A student must not be sent to reset a password over it.
        await expectLater(
          apiReturning(
            '{"error": "student_code (real) or student_code_proto (prototype) is required"}',
            status: 400,
          ).signIn(username: '210145', password: 'hunter2'),
          throwsA(isA<PortalBadReply>()),
        );
      },
    );

    test('a key the portal will not accept is a 401, not a 403', () async {
      // Measured, not assumed: this portal has never sent a 403. A key it does
      // not accept comes back as `401 {"error": "Invalid API key"}` — the same
      // status a refused student gets, which is why the body has to be read.
      //
      // Told apart wrongly, this is the worst message the app can produce: a
      // build with the wrong key tells every student that their own password
      // was refused, and they go and change a password that was fine.
      await expectLater(
        apiReturning(
          '{"error": "Invalid API key"}',
          status: 401,
          key: 'nonsense',
        ).signIn(username: '210145', password: 'hunter2'),
        throwsA(isA<PortalKeyRejected>()),
      );
    });

    test('an unknown student code is a 404, and is wrong details', () async {
      // `404 {"error": "Student not found"}`, measured. Everywhere else a 404
      // means "the portal has no such call"; on `login/` it is the portal
      // rejecting the sign-in, and it used to reach the screen as "Unify
      // can't reach the portal right now".
      await expectLater(
        apiReturning(
          '{"error": "Student not found"}',
          status: 404,
        ).signIn(username: '210145', password: 'hunter2'),
        throwsA(isA<PortalUnauthorized>()),
      );
    });

    test('an empty API key still goes out as an empty header', () async {
      // `PortalRepository.signIn` refuses to send this at all, so it is only
      // reachable through the client directly — but if it ever is sent, the
      // header must be there and empty rather than missing or stale.
      await expectLater(
        apiReturning(
          '{"error": "Invalid API key"}',
          status: 401,
          key: '',
        ).signIn(username: '210145', password: 'hunter2'),
        throwsA(isA<PortalKeyRejected>()),
      );
      expect(sent.headers['X-API-Key'], '');
    });

    test(
      'a 200 with a token nobody recognises is not a wrong password',
      () async {
        // It would be cruel to send a student to reset a password that is fine.
        await expectLater(
          apiReturning('{"ok":true,"session":"abc"}')
              .signIn(username: '210145', password: 'hunter2'),
          throwsA(isA<PortalBadReply>()),
        );
      },
    );

    test('a build nobody passed a key to still has one', () {
      // The iOS bug, as one assertion. `--dart-define` reaches a `flutter
      // build` and nothing else, so an Xcode Run, a Product → Archive or a
      // cloud builder that does not invoke `build.sh` would otherwise produce
      // an app with no key at all — and `PortalRepository.signIn` will not send
      // a login it knows the portal must refuse, so sign-in never reaches the
      // portal. Android never shows it, because `build.sh` is the only way an
      // APK gets made here.
      //
      // This test runs with no dart-defines, exactly like such a build.
      expect(
        UnifyConfig.portalApiKey.trim(),
        isNotEmpty,
        reason:
            'a build made outside build.sh must still be able to sign in; '
            'env/portal.json is committed and the key ships in every binary, '
            'so the default costs nothing and its absence cost iOS',
      );
      expect(UnifyConfig.portalBaseUrl, endsWith('/'));
    });

    test('a token under any of its usual names is found', () async {
      for (final String json in <String>[
        '{"token":"abc"}',
        '{"access":"abc"}',
        '{"access_token":"abc"}',
        '{"key":"abc"}',
        '{"data":{"token":"abc"}}',
      ]) {
        final ({String token, Object profile}) result = await apiReturning(json)
            .signIn(username: '210145', password: 'hunter2');
        expect(result.token, 'abc', reason: json);
      }
    });
  });
}
