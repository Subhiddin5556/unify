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

/// Signing in on a phone whose secure store will not cooperate.
///
/// iOS answers `-34018` from the Keychain for an app it does not like the
/// entitlements of, and that used to end a login three different ways: an
/// exception straight out of `signIn` past every catch in the repository, a
/// sign-in button spinning for ever, and — the quiet one — a student who was
/// accepted by the portal, forgotten by the phone a millisecond later, and put
/// back on the sign-in screen by the first sync with no error anywhere.
void main() {
  /// A keystore that refuses everything, like one with no entitlement.
  PortalRepository repositoryWith(PortalCredentials store, {String key = 'k'}) =>
      PortalRepository(
        PortalApi(
          PortalClient(
            httpClient: MockClient(
              (http.Request request) async => http.Response(
                '{"token":"t1","full_name":"Sharipov Abubakr"}',
                200,
                headers: <String, String>{'content-type': 'application/json'},
              ),
            ),
            baseUrl: 'https://portal.dii.tj/api/mobile/',
            apiKey: key,
          ),
        ),
        store,
        InMemoryTimetableCache(),
        InMemoryPhotoCache(),
        now: () => DateTime(2026, 10, 28, 9),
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
      reason: 'the portal accepted them; the phone forgetting is a lesser thing',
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

  test('a build with no API key says so, rather than blaming the network', () async {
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
  });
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
