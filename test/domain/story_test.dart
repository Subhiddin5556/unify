import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unify/app/config.dart';
import 'package:unify/data/stories/stories_client.dart';
import 'package:unify/domain/models/story.dart';

/// Stories, and the one promise that matters about them.
///
/// The feature is a separate server on somebody else's hardware, which means
/// every interesting case is a failure case: it is missing, it is slow, it
/// answers with a login page, it answers with a 500. **Not one of them may
/// reach the Today screen.** A timetable that stops working because a story
/// server fell over is a worse app than one with no stories at all.
void main() {
  DateTime at(int hour) => DateTime(2026, 10, 5, hour);

  Map<String, Object?> storyJson({
    String id = 'abc',
    String text = 'Midterms move to Block B',
    Map<String, Object?>? style,
    Map<String, Object?>? photo,
    int? expiresAt,
  }) => <String, Object?>{
    'id': id,
    'author': <String, Object?>{
      'code': '26070012',
      'name': 'Barotov Otabek Shuhratovich',
      'short_name': 'Barotov Otabek',
      'initials': 'BO',
    },
    'text': text,
    'style': style ?? <String, Object?>{'size': 'l', 'color': 'amber'},
    'photo': photo,
    'created_at': at(9).millisecondsSinceEpoch,
    'expires_at': expiresAt ?? at(15).millisecondsSinceEpoch,
  };

  group('reading one off the wire', () {
    test('keeps both names, because they are for different places', () {
      // Two words under a 64px avatar on Today; the whole thing at the top of
      // the viewer, the way a chat app shows a full name when you tap in.
      final Story story = Story.fromJson(storyJson())!;
      expect(story.authorShortName, 'Barotov Otabek');
      expect(story.authorName, 'Barotov Otabek Shuhratovich');
      expect(story.authorInitials, 'BO');
    });

    test('reads the style it was sent', () {
      final Story story = Story.fromJson(storyJson())!;
      expect(story.style.size, StoryTextSize.large);
      expect(story.style.colour, StoryTextColour.amber);
    });

    test('falls back rather than failing on a style it has never heard of', () {
      // A server deployed ahead of the app is the normal case, not the
      // exception. A story in a colour this build does not know must still
      // be readable, in some colour.
      final Story story = Story.fromJson(
        storyJson(
          style: <String, Object?>{
            'size': 'enormous',
            'color': 'chartreuse',
            'font': 'blackletter',
            'align': 'justified',
          },
        ),
      )!;
      expect(story.style.size, StoryTextSize.medium);
      expect(story.style.colour, StoryTextColour.white);
      expect(story.style.font, StoryFont.sans);
      expect(story.style.align, StoryAlign.centre);
    });

    test('drops a row with no id or no clock, and keeps the rest', () {
      expect(Story.fromJson(<String, Object?>{'text': 'no id'}), isNull);
      expect(Story.fromJson('not an object'), isNull);
      expect(Story.fromJson(null), isNull);
    });

    test('a story with a photo and no text is a story', () {
      final Story story = Story.fromJson(
        storyJson(
          text: '',
          photo: <String, Object?>{
            'url': 'https://stories.example/media/x.jpg',
            'width': 1440,
            'height': 960,
          },
        ),
      )!;
      expect(story.hasPhoto, isTrue);
      expect(story.hasText, isFalse);
      expect(story.photoWidth, 1440);
    });

    test('expiry is measured against a clock handed in, never DateTime.now()', () {
      // The server decided the expiry. A phone whose clock is two hours out
      // must not hide a story that is still running, nor show one that is not.
      final Story story = Story.fromJson(storyJson())!;
      expect(story.isExpiredAt(at(14)), isFalse);
      expect(story.isExpiredAt(at(15)), isTrue);
      expect(story.remainingAt(at(14)), const Duration(hours: 1));
      expect(story.remainingAt(at(20)), Duration.zero);
    });
  });

  group('the client cannot take the app down', () {
    const String code = '26070012';
    const String token = 'portal-token';

    Future<Stories> fetchAgainst(MockClient mock) => StoriesClient(
      http_: mock,
      baseUrl: 'https://stories.example',
    ).fetch(studentCode: code, portalToken: token, now: at(9));

    test('with no server configured, there is simply nothing', () async {
      final StoriesClient client = StoriesClient(baseUrl: '');
      expect(client.configured, isFalse);
      final Stories stories = await client.fetch(
        studentCode: code,
        portalToken: token,
        now: at(9),
      );
      expect(stories.available, isFalse);
      expect(stories.isEmpty, isTrue);
    });

    test(
      'an address that is not an address is treated as no address',
      () async {
        expect(StoriesClient(baseUrl: 'not a url').configured, isFalse);
        expect(StoriesClient(baseUrl: '   ').configured, isFalse);
      },
    );

    test(
      'a connection that is refused is not an error, it is no row',
      () async {
        final Stories stories = await fetchAgainst(
          MockClient((_) async => throw const SocketishFailure()),
        );
        expect(stories.available, isFalse);
      },
    );

    test('a 500 is not an error, it is no row', () async {
      final Stories stories = await fetchAgainst(
        MockClient((_) async => http.Response('nope', 500)),
      );
      expect(stories.available, isFalse);
    });

    test(
      'a captive portal answering with HTML is not an error either',
      () async {
        // The classic airport-wifi failure: everything returns 200 and a login
        // page. Parsing it must not throw, it must give up.
        final Stories stories = await fetchAgainst(
          MockClient((_) async => http.Response('<html>Sign in</html>', 200)),
        );
        expect(stories.available, isFalse);
      },
    );

    test('the happy path says what may be posted and by whom', () async {
      final Stories stories = await fetchAgainst(
        MockClient((http.Request request) async {
          if (request.url.path.endsWith('/v1/auth')) {
            return http.Response(
              jsonEncode(<String, Object?>{
                'token': 'ours',
                'expires_in': 43200,
                'user': <String, Object?>{
                  'code': code,
                  'name': 'Barotov Otabek',
                  'short_name': 'Barotov Otabek',
                  'admin': true,
                  'superadmin': true,
                },
              }),
              200,
              headers: const <String, String>{
                'content-type': 'application/json',
              },
            );
          }
          expect(request.headers['Authorization'], 'Bearer ours');
          return http.Response(
            jsonEncode(<String, Object?>{
              'stories': <Object?>[
                storyJson(),
                'rubbish',
                storyJson(id: 'two'),
              ],
              'server_time': at(9).millisecondsSinceEpoch,
            }),
            200,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }),
      );

      expect(stories.available, isTrue);
      expect(stories.canPublish, isTrue);
      // The rubbish row is dropped; the two real ones survive.
      expect(stories.items.length, 2);
      expect(stories.serverTime, at(9));
    });

    test(
      'a student is told they may not post, and still gets the stories',
      () async {
        final Stories stories = await fetchAgainst(
          MockClient((http.Request request) async {
            if (request.url.path.endsWith('/v1/auth')) {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'token': 'ours',
                  'expires_in': 43200,
                  'user': <String, Object?>{'code': '27110045', 'admin': false},
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode(<String, Object?>{
                'stories': <Object?>[storyJson()],
              }),
              200,
            );
          }),
        );
        expect(stories.available, isTrue);
        expect(stories.canPublish, isFalse);
        expect(stories.items, hasLength(1));
      },
    );

    test('a story that expired while the screen was open stops being live', () {
      final Story story = Story.fromJson(storyJson())!;
      final Stories stories = Stories(items: <Story>[story]);
      expect(stories.liveAt(at(14)), hasLength(1));
      expect(stories.liveAt(at(16)), isEmpty);
    });
  });

  group('the two superadmins', () {
    test('are the codes the server is configured with', () {
      // Hardcoded on purpose, and only to decide what is on screen. The
      // stories server keeps its own SUPERADMIN_CODES and refuses a publish
      // from anyone else, so this list grants nothing — it just means the one
      // person who needs to post can always find the button.
      expect(UnifyConfig.superadminCodes, <String>['26070012', '260311026']);
      expect(UnifyConfig.isSuperadminCode('26070012'), isTrue);
      expect(UnifyConfig.isSuperadminCode('260311026'), isTrue);
    });

    test('are matched the way the server matches them', () {
      expect(UnifyConfig.isSuperadminCode(' 26070012 '), isTrue);
      expect(UnifyConfig.isSuperadminCode('26070013'), isFalse);
      expect(UnifyConfig.isSuperadminCode(''), isFalse);
      expect(UnifyConfig.isSuperadminCode(null), isFalse);
    });

    test('showing the composer never invents stories to put in it', () {
      const Stories quiet = Stories();
      final Stories lifted = quiet.asPublisher();
      expect(lifted.canPublish, isTrue);
      expect(lifted.items, isEmpty);
      expect(lifted.available, isTrue);
    });

    test('and an unavailable answer is never lifted', () {
      // No server means no row at all, superadmin or not: the composer would
      // have nowhere to send a story.
      expect(Stories.unavailable.available, isFalse);
      expect(Stories.unavailable.canPublish, isFalse);
    });
  });

  group('the host rule', () {
    test('no stories server is compiled into the Dart default', () {
      // The address belongs to a build, not to the source. It arrives through
      // `--dart-define-from-file=env/portal.json`, so a clone with no env file
      // — and every test run — has no second host at all, and the privacy
      // policy that ships by default stays true.
      expect(
        UnifyConfig.storiesBaseUrl,
        isEmpty,
        reason:
            'STORIES_BASE_URL has a default in config.dart. Put the address in '
            'env/portal.json instead, where a build picks it up and a clone '
            'does not.',
      );
      expect(UnifyConfig.storiesEnabled, isFalse);
    });

    test('and whatever env/portal.json carries is https, or nothing', () {
      // A release build has no cleartext permission — the Android exception is
      // debug-only — so an http:// address compiled into a store build fails
      // on every phone, silently, as "the row never appears". `build.sh`
      // refuses that case; this is the same rule, checked without a build.
      final File file = File('env/portal.json');
      if (!file.existsSync()) return;

      final Object? parsed = jsonDecode(file.readAsStringSync());
      if (parsed is! Map<String, Object?>) return;
      final Object? configured = parsed['STORIES_BASE_URL'];
      if (configured is! String || configured.trim().isEmpty) return;

      expect(
        configured,
        startsWith('https://'),
        reason:
            'env/portal.json points stories at $configured. A release build '
            'cannot use plain HTTP, so this would ship a story row that never '
            'appears.',
      );
    });
  });
}

/// Stands in for a dead socket: the client must not care which exception.
final class SocketishFailure implements Exception {
  const SocketishFailure();
}
