import 'dart:convert';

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

  PortalApi apiReturning(
    String body, {
    int status = 200,
    String base = 'https://portal.dii.tj/api/mobile/',
    String key = 'dii-mobile-2026',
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
      await apiReturning('{"token":"abc"}').signIn(
        username: '210145',
        password: 'hunter2',
      );

      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://portal.dii.tj/api/mobile/login/');
    });

    test('carries the API key, and JSON', () async {
      await apiReturning('{"token":"abc"}').signIn(
        username: '210145',
        password: 'hunter2',
      );

      expect(sent.headers['X-API-Key'], 'dii-mobile-2026');
      expect(sent.headers['Content-Type'], contains('application/json'));
      // Not signed in yet, so there is nothing to bear.
      expect(sent.headers.containsKey('Authorization'), isFalse);
    });

    test('sends student_id and password, and nothing else', () async {
      await apiReturning('{"token":"abc"}').signIn(
        username: '210145',
        password: 'hunter2',
      );

      expect(jsonDecode(sent.body), <String, Object?>{
        'student_id': '210145',
        'password': 'hunter2',
      });
    });

    test('trims a student ID someone typed with a space on the end', () async {
      await apiReturning('{"token":"abc"}').signIn(
        username: '  210145 ',
        password: 'hunter2',
      );

      expect((jsonDecode(sent.body) as Map<String, Object?>)['student_id'], '210145');
    });

    test('a base URL with no trailing slash loses /mobile — so it has one', () {
      // Uri.resolve is relative: without the slash, "login/" replaces the last
      // segment instead of being appended. This is the whole reason the base
      // URL in env/portal.json and the default in UnifyConfig both end in one.
      expect(
        Uri.parse('https://portal.dii.tj/api/mobile').resolve('login/').toString(),
        'https://portal.dii.tj/api/login/',
      );
      expect(
        Uri.parse('https://portal.dii.tj/api/mobile/').resolve('login/').toString(),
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
      expect(sent.headers['X-API-Key'], 'dii-mobile-2026');
    });

    test('the photo asks for an image', () async {
      await apiReturning('').photo('TOKEN123');

      expect(sent.url.toString(), 'https://portal.dii.tj/api/mobile/photo/');
      expect(sent.headers['Accept'], contains('image/jpeg'));
    });
  });

  group('what a failure is told apart as', () {
    test('401 is wrong details', () async {
      await expectLater(
        apiReturning('{"detail":"no"}', status: 401).signIn(
          username: '210145',
          password: 'wrong',
        ),
        throwsA(isA<PortalUnauthorized>()),
      );
    });

    test('403 is the app\'s key, not the student', () async {
      await expectLater(
        apiReturning('{"detail":"bad key"}', status: 403).signIn(
          username: '210145',
          password: 'hunter2',
        ),
        throwsA(isA<PortalKeyRejected>()),
      );
    });

    test('an empty API key is what a build with no env file sends', () async {
      // The one that bites a plain `flutter run`: PORTAL_API_KEY has no
      // default, so the header goes out empty and the portal answers 403.
      await expectLater(
        apiReturning('{"detail":"bad key"}', status: 403, key: '').signIn(
          username: '210145',
          password: 'hunter2',
        ),
        throwsA(isA<PortalKeyRejected>()),
      );
      expect(sent.headers['X-API-Key'], '');
    });

    test('a 200 with a token nobody recognises is not a wrong password', () async {
      // It would be cruel to send a student to reset a password that is fine.
      await expectLater(
        apiReturning('{"ok":true,"session":"abc"}').signIn(
          username: '210145',
          password: 'hunter2',
        ),
        throwsA(isA<PortalBadReply>()),
      );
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
