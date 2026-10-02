import 'package:meta/meta.dart';

/// Something the admin wants every affected student to read.
///
/// [courseIds] being null means everyone.
@immutable
final class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    this.courseIds,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;

  /// Null = everyone.
  final List<String>? courseIds;

  final DateTime createdAt;

  bool get isForEveryone => courseIds == null;

  @override
  bool operator ==(Object other) =>
      other is Announcement &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, title, body, createdAt);

  @override
  String toString() => 'Announcement($title)';
}

/// What the Updates feed shows: announcements and timetable changes together,
/// newest first.
enum UpdateKind { announcement, timetableChange }

@immutable
final class UpdateItem {
  const UpdateItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.date,
    this.courseId,
    this.unread = false,
  });

  final String id;
  final UpdateKind kind;
  final String title;
  final String body;
  final DateTime createdAt;

  /// The date a change applies to. Tapping opens that day. Null for
  /// announcements that aren't about one date.
  final DateTime? date;

  final String? courseId;
  final bool unread;

  UpdateItem copyWith({bool? unread}) => UpdateItem(
    id: id,
    kind: kind,
    title: title,
    body: body,
    createdAt: createdAt,
    date: date,
    courseId: courseId,
    unread: unread ?? this.unread,
  );

  @override
  bool operator ==(Object other) =>
      other is UpdateItem && other.id == id && other.unread == unread;

  @override
  int get hashCode => Object.hash(id, unread);

  @override
  String toString() => 'UpdateItem(${kind.name}, $title)';
}
