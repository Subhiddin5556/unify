import 'package:meta/meta.dart';

/// Something the university published for students to read.
///
/// A post, with a title, a body and when it went out. The body is plain text
/// as far as the app is concerned, except that any URL in it is made tappable
/// — a dean's office posting a form link is the whole reason this screen is
/// worth having.
@immutable
final class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    this.postedAt,
    this.author,
  });

  final String id;
  final String title;
  final String body;

  /// When it was published. Null when the portal does not say, in which case
  /// the screen simply shows no date rather than inventing one.
  final DateTime? postedAt;

  /// Who posted it — a department, usually.
  final String? author;

  /// Every link in the body, in the order they appear.
  List<Uri> get links => <Uri>[
    for (final RegExpMatch match in linkPattern.allMatches(body))
      if (Uri.tryParse(match.group(0)!) case final Uri url) url,
  ];

  bool get hasLinks => linkPattern.hasMatch(body);

  /// `http://…` and `https://…`, stopping before trailing punctuation so a
  /// link at the end of a sentence does not swallow the full stop.
  static final RegExp linkPattern = RegExp(
    r'https?://[^\s<>"]+[^\s<>".,;:!?)\]]',
    caseSensitive: false,
  );

  @override
  bool operator ==(Object other) =>
      other is Announcement &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.postedAt == postedAt &&
      other.author == author;

  @override
  int get hashCode => Object.hash(id, title, body, postedAt, author);

  @override
  String toString() => 'Announcement($title)';
}

/// What `GET updates/` came back with.
///
/// [available] is false when the portal has no such endpoint — which is where
/// things stand today. An empty list and a missing endpoint look identical to
/// a student otherwise, and they are not the same thing: one means nobody has
/// posted, the other means nobody can.
@immutable
final class Announcements {
  const Announcements({
    this.posts = const <Announcement>[],
    this.available = true,
  });

  static const Announcements unavailable = Announcements(available: false);

  final List<Announcement> posts;
  final bool available;

  bool get isEmpty => posts.isEmpty;
}
