import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_updates_parse.dart';
import 'package:unify/domain/models.dart';

/// The announcements call the portal does not have yet.
///
/// These tests *are* the request to the portal team: this is the shape the app
/// will read, and every field but the body is optional. When the endpoint
/// lands, confirming it is reading this file rather than writing a parser.
void main() {
  test('the shape being asked for', () {
    final Announcements updates = PortalUpdatesParse.parse(
      jsonDecode('''
      [
        {
          "id": 12,
          "title": "Midterm timetable published",
          "body": "It is at https://portal.dii.tj/exams/ from Monday.",
          "published_at": "2026-10-14T09:30:00Z",
          "author": "Dean's office"
        }
      ]'''),
    );

    expect(updates.available, isTrue);
    expect(updates.posts, hasLength(1));
    final Announcement post = updates.posts.single;
    expect(post.title, 'Midterm timetable published');
    expect(post.author, "Dean's office");
    expect(post.postedAt, DateTime(2026, 10, 14));
    expect(post.links.single.toString(), 'https://portal.dii.tj/exams/');
  });

  test('newest first, and undated posts sink', () {
    final Announcements updates = PortalUpdatesParse.parse(
      jsonDecode('''
      {"results": [
        {"title": "Older", "body": "...", "published_at": "2026-10-01"},
        {"title": "No date", "body": "..."},
        {"title": "Newer", "body": "...", "published_at": "2026-10-14"}
      ]}'''),
    );

    expect(updates.posts.map((Announcement p) => p.title), <String>[
      'Newer',
      'Older',
      'No date',
    ]);
  });

  test('a link at the end of a sentence keeps the full stop out of it', () {
    final Announcements updates = PortalUpdatesParse.parse(<Object?>[
      <String, Object?>{
        'body': 'Forms are at https://portal.dii.tj/forms/. Deadline Friday.',
      },
    ]);

    expect(
      updates.posts.single.links.single.toString(),
      'https://portal.dii.tj/forms/',
    );
  });

  test('several links in one post, in the order they appear', () {
    final Announcements updates = PortalUpdatesParse.parse(<Object?>[
      <String, Object?>{
        'body': 'See http://a.example/one and https://b.example/two today',
      },
    ]);

    expect(updates.posts.single.links.map((Uri u) => u.host), <String>[
      'a.example',
      'b.example',
    ]);
  });

  test('a post with no body still shows, if it has a title', () {
    final Announcements updates = PortalUpdatesParse.parse(<Object?>[
      <String, Object?>{'title': 'Campus closed tomorrow'},
    ]);
    expect(updates.posts.single.title, 'Campus closed tomorrow');
    expect(updates.posts.single.hasLinks, isFalse);
  });

  test('a post with neither is not a post', () {
    expect(
      PortalUpdatesParse.parse(<Object?>[
        <String, Object?>{'id': 4},
      ]).posts,
      isEmpty,
    );
  });

  test('nothing, or nonsense, is no posts rather than a crash', () {
    expect(PortalUpdatesParse.parse(null).posts, isEmpty);
    expect(PortalUpdatesParse.parse('<html>502</html>').posts, isEmpty);
    // Still "available": a reply that could be read and held nothing is
    // different from an endpoint that is not there.
    expect(PortalUpdatesParse.parse(null).available, isTrue);
    expect(Announcements.unavailable.available, isFalse);
  });

  test('an id is derived when the portal does not send one, and is stable', () {
    Announcements parse() => PortalUpdatesParse.parse(<Object?>[
      <String, Object?>{'title': 'Same', 'body': 'post'},
    ]);
    expect(parse().posts.single.id, parse().posts.single.id);
  });
}
