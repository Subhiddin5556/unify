import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

    test('an empty API key is what a build with no env file sends', () async {
      // The one that bites a plain `flutter run`: PORTAL_API_KEY has no
      // default, so the header goes out empty and the portal answers 403.
      await expectLater(
        apiReturning(
          '{"detail":"bad key"}',
          status: 403,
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
