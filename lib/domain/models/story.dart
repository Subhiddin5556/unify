import 'package:meta/meta.dart';

/// How big the text sits on a story. The composer offers three, the server
/// stores one of three, and anything else falls back to [medium].
enum StoryTextSize {
  small('s'),
  medium('m'),
  large('l');

  const StoryTextSize(this.wire);
  final String wire;

  static StoryTextSize parse(Object? raw) => switch (raw) {
    's' => StoryTextSize.small,
    'l' => StoryTextSize.large,
    _ => StoryTextSize.medium,
  };
}

/// The four colours a story's text may be.
///
/// Three of them are the app's own tokens and the fourth is black, which is
/// the only one that reads on a photo of a white noticeboard.
enum StoryTextColour {
  white('white'),
  amber('amber'),
  blue('blue'),
  black('black');

  const StoryTextColour(this.wire);
  final String wire;

  static StoryTextColour parse(Object? raw) => switch (raw) {
    'amber' => StoryTextColour.amber,
    'blue' => StoryTextColour.blue,
    'black' => StoryTextColour.black,
    _ => StoryTextColour.white,
  };
}

enum StoryFont {
  sans('sans'),
  serif('serif'),
  mono('mono');

  const StoryFont(this.wire);
  final String wire;

  static StoryFont parse(Object? raw) => switch (raw) {
    'serif' => StoryFont.serif,
    'mono' => StoryFont.mono,
    _ => StoryFont.sans,
  };
}

enum StoryAlign {
  left('left'),
  centre('center'),
  right('right');

  const StoryAlign(this.wire);
  final String wire;

  static StoryAlign parse(Object? raw) => switch (raw) {
    'left' => StoryAlign.left,
    'right' => StoryAlign.right,
    _ => StoryAlign.centre,
  };
}

/// How a story's text is drawn. Four independent choices, every one of which
/// has a safe default, so a story published by a newer composer than this
/// build knows about still renders.
@immutable
final class StoryStyle {
  const StoryStyle({
    this.size = StoryTextSize.medium,
    this.colour = StoryTextColour.white,
    this.font = StoryFont.sans,
    this.align = StoryAlign.centre,
  });

  final StoryTextSize size;
  final StoryTextColour colour;
  final StoryFont font;
  final StoryAlign align;

  StoryStyle copyWith({
    StoryTextSize? size,
    StoryTextColour? colour,
    StoryFont? font,
    StoryAlign? align,
  }) => StoryStyle(
    size: size ?? this.size,
    colour: colour ?? this.colour,
    font: font ?? this.font,
    align: align ?? this.align,
  );

  @override
  bool operator ==(Object other) =>
      other is StoryStyle &&
      other.size == size &&
      other.colour == colour &&
      other.font == font &&
      other.align == align;

  @override
  int get hashCode => Object.hash(size, colour, font, align);
}

/// One story: a photo, a line of text, and the moment it stops existing.
@immutable
final class Story {
  const Story({
    required this.id,
    required this.authorCode,
    required this.authorName,
    required this.authorShortName,
    required this.authorInitials,
    required this.text,
    required this.style,
    required this.createdAt,
    required this.expiresAt,
    this.photoUrl,
    this.photoWidth,
    this.photoHeight,
  });

  final String id;

  /// The student code the server proved this came from. Only ever compared,
  /// never shown: a name is what a reader needs.
  final String authorCode;

  /// The whole name, surname first, for the top of the viewer.
  final String authorName;

  /// The first two words of it, which is what fits under a 64px avatar.
  final String authorShortName;

  final String authorInitials;

  final String text;
  final StoryStyle style;

  final DateTime createdAt;
  final DateTime expiresAt;

  /// Absolute, and built by the server rather than here: the app has no
  /// business knowing how that server lays out its disk.
  final String? photoUrl;
  final int? photoWidth;
  final int? photoHeight;

  bool get hasPhoto => photoUrl != null && photoUrl!.isNotEmpty;
  bool get hasText => text.trim().isNotEmpty;

  /// A story whose moment has passed, measured against a clock passed in
  /// rather than `DateTime.now()` — the server's clock is the one that
  /// decided the expiry, and a phone's can be wrong by hours.
  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);

  Duration remainingAt(DateTime now) {
    final Duration left = expiresAt.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  static Story? fromJson(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final String? id = _string(raw['id']);
    if (id == null) return null;

    final Map<String, Object?> author = raw['author'] is Map<String, Object?>
        ? raw['author']! as Map<String, Object?>
        : const <String, Object?>{};
    final Map<String, Object?> style = raw['style'] is Map<String, Object?>
        ? raw['style']! as Map<String, Object?>
        : const <String, Object?>{};
    final Map<String, Object?>? photo = raw['photo'] is Map<String, Object?>
        ? raw['photo']! as Map<String, Object?>
        : null;

    final DateTime? created = _time(raw['created_at']);
    final DateTime? expires = _time(raw['expires_at']);
    if (created == null || expires == null) return null;

    final String code = _string(author['code']) ?? '';
    final String name = _string(author['name']) ?? code;
    final String short = _string(author['short_name']) ?? name;

    return Story(
      id: id,
      authorCode: code,
      authorName: name,
      authorShortName: short,
      authorInitials: _string(author['initials']) ?? _initialsOf(short),
      text: _string(raw['text']) ?? '',
      style: StoryStyle(
        size: StoryTextSize.parse(style['size']),
        colour: StoryTextColour.parse(style['color']),
        font: StoryFont.parse(style['font']),
        align: StoryAlign.parse(style['align']),
      ),
      createdAt: created,
      expiresAt: expires,
      photoUrl: photo == null ? null : _string(photo['url']),
      photoWidth: _int(photo?['width']),
      photoHeight: _int(photo?['height']),
    );
  }

  @override
  bool operator ==(Object other) => other is Story && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Story($id by $authorShortName)';
}

/// What the stories server came back with.
///
/// [available] is false when there is no server configured, or it could not
/// be reached, or it answered with nonsense. **Every one of those is the same
/// thing to a student: no row.** The distinction only exists so the row can
/// be absent rather than empty — an empty row is a thing that looks broken,
/// and a missing one looks like a feature that was never there.
@immutable
final class Stories {
  const Stories({
    this.items = const <Story>[],
    this.available = true,
    this.serverTime,
    this.canPublish = false,
  });

  /// No server, or the server is down. The Today screen renders nothing.
  static const Stories unavailable = Stories(available: false);

  final List<Story> items;
  final bool available;

  /// The server's own clock when it answered, so a countdown does not depend
  /// on the phone's being right.
  final DateTime? serverTime;

  /// Whether this student may post. The composer is hidden when false — which
  /// is a courtesy, not a lock: the server refuses regardless.
  final bool canPublish;

  bool get isEmpty => items.isEmpty;

  /// The same answer, with the composer shown.
  ///
  /// For a build that recognises this student as a superadmin when the
  /// server has not said so — see `UnifyConfig.superadminCodes`. It changes
  /// what is on screen, never what the server will accept.
  Stories asPublisher() => Stories(
    items: items,
    available: available,
    serverTime: serverTime,
    canPublish: true,
  );

  /// The live ones at [now], newest first. Belt and braces: the server
  /// already filters, but a story can expire while the screen is open.
  List<Story> liveAt(DateTime now) =>
      items.where((Story story) => !story.isExpiredAt(now)).toList();
}

String? _string(Object? raw) {
  if (raw is String) {
    final String trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (raw is num) return raw.toString();
  return null;
}

int? _int(Object? raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw.trim());
  return null;
}

DateTime? _time(Object? raw) {
  final int? millis = _int(raw);
  if (millis == null) return null;
  return DateTime.fromMillisecondsSinceEpoch(millis);
}

String _initialsOf(String name) {
  final List<String> parts = name
      .split(RegExp(r'\s+'))
      .where((String part) => part.isNotEmpty)
      .take(2)
      .toList();
  if (parts.isEmpty) return '?';
  return parts.map((String part) => part[0]).join().toUpperCase();
}
