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

/// A saved publish, and what it looked like.
///
/// Readme §8: every publish and edit saves one of these — the time, a summary,
/// and a snapshot of the affected courses — and "restore" re-publishes a
/// snapshot through exactly the same path as any other publish.
@immutable
final class TimetableVersion {
  const TimetableVersion({
    required this.id,
    required this.createdAt,
    required this.summary,
    this.courseIds = const <String>[],
    this.courseNames = const <String>[],
  });

  final String id;
  final DateTime createdAt;
  final String summary;
  final List<String> courseIds;

  /// Short names, for showing which courses a version covers.
  final List<String> courseNames;

  @override
  bool operator ==(Object other) =>
      other is TimetableVersion &&
      other.id == id &&
      other.createdAt == createdAt &&
      other.summary == summary;

  @override
  int get hashCode => Object.hash(id, createdAt, summary);

  @override
  String toString() => 'TimetableVersion($summary, $createdAt)';
}

/// The three numbers on the admin dashboard. No charts.
@immutable
final class AdminStats {
  const AdminStats({
    this.courseCount = 0,
    this.activeStudents = 0,
    this.lastPublishedAt,
  });

  final int courseCount;

  /// Devices that opened the app in the last 30 days.
  final int activeStudents;

  final DateTime? lastPublishedAt;
}
