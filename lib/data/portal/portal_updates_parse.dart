import '../../domain/models/announcement.dart';
import 'portal_json.dart';

/// `GET updates/`, whichever shape it turns out to have.
///
/// **No such endpoint exists yet.** The portal publishes `login/`, `schedule/`
/// and `photo/`, and nothing else. This is written to a contract so that the
/// day it is added the app needs no change above the data layer — and so that
/// the request to the portal team can be a shape rather than a conversation:
///
/// ```json
/// [
///   {
///     "id": 12,
///     "title": "Midterm timetable published",
///     "body": "The midterm timetable is at https://portal.dii.tj/exams/ ...",
///     "published_at": "2026-10-14T09:30:00Z",
///     "author": "Dean's office"
///   }
/// ]
/// ```
///
/// A bare list or `{"results": [...]}` are both read, and every field but the
/// body is optional. Until the endpoint exists, a 404 comes back as
/// [Announcements.unavailable] and the screen says so in as many words.
abstract final class PortalUpdatesParse {
  static Announcements parse(Object? json) {
    final List<Announcement> posts = <Announcement>[
      for (final Object? row in Json.list(_unwrap(json)))
        if (_post(row) case final Announcement post) post,
    ];
    posts.sort((Announcement a, Announcement b) {
      // Newest first. Anything undated sinks to the bottom rather than
      // claiming the top by accident.
      final DateTime? left = a.postedAt;
      final DateTime? right = b.postedAt;
      if (left == null || right == null) {
        return left == null ? 1 : -1;
      }
      return right.compareTo(left);
    });
    return Announcements(posts: List<Announcement>.unmodifiable(posts));
  }

  static Object? _unwrap(Object? json) {
    if (json is Map<String, Object?>) {
      for (final String key in <String>[
        'results',
        'updates',
        'announcements',
        'posts',
        'items',
        'data',
      ]) {
        final Object? nested = json[key];
        if (nested is List<Object?>) {
          return nested;
        }
      }
    }
    return json;
  }

  static Announcement? _post(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final String? body = Json.first(raw, <String>[
      'body',
      'text',
      'content',
      'message',
      'description',
    ]);
    final String? title = Json.first(raw, <String>[
      'title',
      'heading',
      'subject',
      'name',
    ]);
    // A post with neither a title nor a body is not a post.
    if (body == null && title == null) {
      return null;
    }

    return Announcement(
      id:
          Json.first(raw, <String>['id', 'pk', 'uuid']) ??
          '${title ?? ''}|${body ?? ''}'.hashCode.toString(),
      title: title ?? '',
      body: body ?? '',
      postedAt: Json.date(
        raw['published_at'] ??
            raw['created_at'] ??
            raw['date'] ??
            raw['posted_at'],
      ),
      author: Json.first(raw, <String>[
        'author',
        'department',
        'posted_by',
        'source',
      ]),
    );
  }
}
