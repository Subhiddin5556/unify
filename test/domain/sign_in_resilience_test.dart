import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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

/// Signing in on a phone whose secure store will not cooperate.
///
/// iOS answers `-34018` from the Keychain for an app it does not like the
/// entitlements of, and that used to end a login three different ways: an
/// exception straight out of `signIn` past every catch in the repository, a
/// sign-in button spinning for ever, and — the quiet one — a student who was
/// accepted by the portal, forgotten by the phone a millisecond later, and put
/// back on the sign-in screen by the first sync with no error anywhere.
void main() {
  /// A repository talking to a portal that answers one call differently from
  /// another — a dead token on `schedule/` and a refused renewal on `login/`.
  PortalRepository repositoryAnswering(
    PortalCredentials store,
    MockClientHandler handler, {
    String key = 'k',
  }) => PortalRepository(
    PortalApi(
      PortalClient(
        httpClient: MockClient(handler),
        baseUrl: 'https://portal.dii.tj/api/mobile/',
        apiKey: key,
      ),
    ),
    store,
    InMemoryTimetableCache(),
    InMemoryPhotoCache(),
    now: () => DateTime(2026, 10, 28, 9),
  );

  /// The same, for a portal that answers every call the same way.
  PortalRepository repositoryWith(
    PortalCredentials store, {
    String key = 'k',
    String body = '{"token":"t1","full_name":"Sharipov Abubakr"}',
    int status = 200,
  }) => repositoryAnswering(
    store,
    (http.Request request) async => http.Response(
      body,
      status,
      headers: <String, String>{'content-type': 'application/json'},
    ),
    key: key,
  );

  test('a store that throws does not take the sign-in down with it', () async {
    final PortalRepository repository = repositoryWith(_RefusingStore());

    final SignInResult result = await repository.signIn(
      username: '210145',
      password: 'hunter2',
      staySignedIn: true,
    );

    expect(
      result,
      isA<SignedIn>(),
      reason:
          'the portal accepted them; the phone forgetting is a lesser thing',
    );
  });

  test('and the session still stands for this launch', () async {
    // The bug that looked like "all logins are failing": nothing was stored,
    // so the first sync found no session, ended it, and bounced the student
    // back to the sign-in screen.
    final KeystorePortalCredentials store = KeystorePortalCredentials(
      _RefusingStorage(),
    );
    final PortalRepository repository = repositoryWith(store);

    await repository.signIn(
      username: '210145',
      password: 'hunter2',
      staySignedIn: true,
    );

    expect(await repository.signedIn(), isNotNull);
    expect((await repository.signedIn())!.username, '210145');
    expect(
      await repository.sync(),
      isNot(isA<SyncSignedOut>()),
      reason: 'a sync must not end a session the portal just granted',
    );
  });

  test('signing out works on a phone whose keystore does not', () async {
    final KeystorePortalCredentials store = KeystorePortalCredentials(
      _RefusingStorage(),
    );
    final PortalRepository repository = repositoryWith(store);
    await repository.signIn(
      username: '210145',
      password: 'hunter2',
      staySignedIn: true,
    );

    await repository.signOut();

    expect(await repository.signedIn(), isNull);
  });

  // The portal answers a student code it has never heard of with
  // `404 {"error": "Student not found"}`, not the 401 a wrong password gets.
  // Every other call treats a 404 as "the portal has no such endpoint", and on
  // `login/` that reading had no handler anywhere above it: the failure left
  // `signIn` as an unhandled exception, and the sign-in screen's last-resort
  // catch told a student who had mistyped their ID that Unify could not reach
  // the portal. They were looking at their wi-fi while the portal was busy
  // answering them.
  group('a student code the portal has never heard of', () {
    const String notFound = '{"error": "Student not found"}';

    test('is named as the username, not as an unreachable portal', () async {
      final PortalRepository repository = repositoryWith(
        InMemoryPortalCredentials(),
        body: notFound,
        status: 404,
      );

      expect(
        await repository.signIn(
          username: '210145',
          password: 'hunter2',
          staySignedIn: true,
        ),
        isA<SignInUnknownUser>(),
        reason:
            'the portal answered, and said which half was wrong: the screen '
            'puts "No account found with this username" under the username '
            'field rather than making them retype a password that is fine',
      );
    });

    test(
      'but a 404 from the call itself is not blamed on the username',
      () async {
        // The other 404. `login/` moving or being withdrawn answers Django's
        // own `{"detail": "Not found."}`, which says nothing about a student —
        // and telling a whole university that their usernames do not exist,
        // while every other call 404s too, is the worse of the two mistakes.
        // So an unrecognised 404 keeps the older, vaguer reading.
        for (final String body in <String>[
          '{"detail": "Not found."}',
          '{"error": "Endpoint removed"}',
          '{}',
          '',
        ]) {
          final PortalRepository repository = repositoryWith(
            InMemoryPortalCredentials(),
            body: body,
            status: 404,
          );

          expect(
            await repository.signIn(
              username: '210145',
              password: 'hunter2',
              staySignedIn: true,
            ),
            isA<SignInRejected>(),
            reason: '$body names no student, so it cannot accuse one',
          );
        }
      },
    );

    test('and a wrong password is the password, never the username', () async {
      // The 401 half of the pair. Both halves are asserted here because the
      // screen puts them under different fields, and getting them the wrong
      // way round sends a student to reset a password that was fine.
      final PortalRepository repository = repositoryWith(
        InMemoryPortalCredentials(),
        body: '{"error": "Invalid credentials"}',
        status: 401,
      );

      expect(
        await repository.signIn(
          username: '210145',
          password: 'wrong',
          staySignedIn: true,
        ),
        isA<SignInRejected>(),
      );
    });

    test('and nothing escapes signIn to be caught by the screen', () async {
      final PortalRepository repository = repositoryWith(
        InMemoryPortalCredentials(),
        body: notFound,
        status: 404,
      );

      // The symptom, rather than the cause: whatever the portal says, this
      // returns a result. An exception here is what left the sign-in button
      // spinning and the student reading about the network.
      await expectLater(
        repository.signIn(
          username: '210145',
          password: 'hunter2',
          staySignedIn: true,
        ),
        completion(isA<SignInResult>()),
      );
    });

    test('ends the session when it happens to a renewal', () async {
      // The other half: an account that existed at sign-in and does not now.
      // The kept password buys a renewal, the renewal 404s, and that is the
      // one case where the student has to be asked again — not told the portal
      // is offline and left looking at a cached semester that will never
      // refresh.
      final PortalRepository repository = repositoryAnswering(
        InMemoryPortalCredentials(
          const PortalSession(
            student: StudentProfile(username: '210145'),
            token: 'expired',
            password: 'hunter2',
          ),
        ),
        (http.Request request) async => http.Response(
          request.url.path.endsWith('/login/') ? notFound : '{}',
          request.url.path.endsWith('/login/') ? 404 : 401,
          headers: <String, String>{'content-type': 'application/json'},
        ),
      );

      expect(await repository.sync(), isA<SyncSignedOut>());
    });
  });

  test(
    'a build with no API key says so, rather than blaming the network',
    () async {
      final PortalRepository repository = repositoryWith(
        InMemoryPortalCredentials(),
        key: '',
      );

      expect(
        await repository.signIn(
          username: '210145',
          password: 'hunter2',
          staySignedIn: true,
        ),
        isA<SignInNoKey>(),
      );
    },
  );
}

/// Throws on every write, as a Keychain without entitlements does.
class _RefusingStore implements PortalCredentials {
  @override
  Future<PortalSession?> read() async => null;

  @override
  Future<void> write(PortalSession session) async =>
      throw Exception('-34018 errSecMissingEntitlement');

  @override
  Future<void> clear() async {}
}

/// The platform channel giving way underneath `KeystorePortalCredentials`.
class _RefusingStorage implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw Exception('-34018 errSecMissingEntitlement');
}
