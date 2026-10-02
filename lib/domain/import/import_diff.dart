import 'package:meta/meta.dart';

import '../models/course.dart';
import '../models/enums.dart';
import '../models/timetable.dart';
import 'import_parse.dart';

/// A slot that exists in both the file and the database, with different details.
@immutable
final class ChangedLesson {
  const ChangedLesson({required this.before, required this.after});

  final Lesson before;
  final Lesson after;

  /// Which fields actually differ, so the preview can show "204 → 311" rather
  /// than restating the whole lesson.
  List<({String field, String? before, String? after})> get differences =>
      <({String field, String? before, String? after})>[
        if (before.subject != after.subject)
          (field: 'subject', before: before.subject, after: after.subject),
        if (before.end != after.end)
          (field: 'end', before: before.end.format(), after: after.end.format()),
        if (before.room != after.room)
          (field: 'room', before: before.room, after: after.room),
        if (before.building != after.building)
          (field: 'building', before: before.building, after: after.building),
        if (before.teacher != after.teacher)
          (field: 'teacher', before: before.teacher, after: after.teacher),
        if (before.type != after.type)
          (field: 'type', before: before.type.name, after: after.type.name),
        if (before.notes != after.notes)
          (field: 'notes', before: before.notes, after: after.notes),
      ];
}

/// What publishing this file would do to one course.
@immutable
final class CourseDiff {
  const CourseDiff({
    required this.courseId,
    required this.shortName,
    this.added = const <Lesson>[],
    this.changed = const <ChangedLesson>[],
    this.removed = const <Lesson>[],
    this.unchanged = 0,
    this.orphanedChanges = const <LessonChange>[],
  });

  final String courseId;
  final String shortName;

  final List<Lesson> added;
  final List<ChangedLesson> changed;
  final List<Lesson> removed;

  /// Slots that are identical in both. Counted rather than listed — a preview
  /// that lists forty unchanged lessons hides the three that moved.
  final int unchanged;

  /// One-day changes that point at lessons this publish would remove. Readme §8
  /// requires these to be listed as "will be removed", because a cancellation
  /// quietly disappearing is how a student ends up at a class that isn't on.
  final List<LessonChange> orphanedChanges;

  bool get hasChanges =>
      added.isNotEmpty || changed.isNotEmpty || removed.isNotEmpty;
}

/// Everything publishing this file would do.
@immutable
final class ImportPreview {
  const ImportPreview(this.courses);

  final List<CourseDiff> courses;

  int get addedCount =>
      courses.fold(0, (int sum, CourseDiff c) => sum + c.added.length);
  int get changedCount =>
      courses.fold(0, (int sum, CourseDiff c) => sum + c.changed.length);
  int get removedCount =>
      courses.fold(0, (int sum, CourseDiff c) => sum + c.removed.length);
  int get unchangedCount =>
      courses.fold(0, (int sum, CourseDiff c) => sum + c.unchanged);
  int get orphanedChangeCount =>
      courses.fold(0, (int sum, CourseDiff c) => sum + c.orphanedChanges.length);

  bool get hasChanges => courses.any((CourseDiff c) => c.hasChanges);

  /// A one-line summary, for the version history.
  String get summary {
    final List<String> parts = <String>[
      if (addedCount > 0) '$addedCount added',
      if (changedCount > 0) '$changedCount changed',
      if (removedCount > 0) '$removedCount removed',
    ];
    return parts.isEmpty ? 'No changes' : parts.join(', ');
  }
}

/// Works out what publishing [parsed] would do to [existing].
///
/// Readme §8: lessons are matched by **day + start time + week + subgroup** —
/// the slot — and the same slot with different details counts as "changed".
/// Only the courses the file mentions are compared; the rest are untouched and
/// do not appear.
ImportPreview buildPreview({
  required ParsedImport parsed,
  required List<Lesson> existing,
  required List<Course> courses,
  List<LessonChange> existingChanges = const <LessonChange>[],
}) {
  final Map<String, Course> byId = <String, Course>{
    for (final Course c in courses) c.id: c,
  };

  final List<CourseDiff> diffs = <CourseDiff>[];

  for (final String courseId in parsed.courseIds) {
    final Map<String, Lesson> incoming = <String, Lesson>{
      for (final ImportedLesson l in parsed.lessons)
        if (l.lesson.courseId == courseId) l.lesson.slotKey: l.lesson,
    };
    final Map<String, Lesson> current = <String, Lesson>{
      for (final Lesson l in existing)
        if (l.courseId == courseId) l.slotKey: l,
    };

    final List<Lesson> added = <Lesson>[];
    final List<ChangedLesson> changed = <ChangedLesson>[];
    final List<Lesson> removed = <Lesson>[];
    int unchanged = 0;

    for (final MapEntry<String, Lesson> entry in incoming.entries) {
      final Lesson? before = current[entry.key];
      if (before == null) {
        added.add(entry.value);
      } else if (before.sameContentAs(entry.value)) {
        unchanged++;
      } else {
        changed.add(ChangedLesson(before: before, after: entry.value));
      }
    }

    for (final MapEntry<String, Lesson> entry in current.entries) {
      if (!incoming.containsKey(entry.key)) {
        removed.add(entry.value);
      }
    }

    final Set<String> removedIds = removed.map((Lesson l) => l.id).toSet();
    final List<LessonChange> orphaned = existingChanges
        .where(
          (LessonChange c) =>
              c.courseId == courseId &&
              c.kind != ChangeKind.extra &&
              c.lessonId != null &&
              removedIds.contains(c.lessonId),
        )
        .toList(growable: false);

    int byStart(Lesson a, Lesson b) {
      final int day = a.weekday.compareTo(b.weekday);
      return day != 0 ? day : a.start.compareTo(b.start);
    }

    diffs.add(
      CourseDiff(
        courseId: courseId,
        shortName: byId[courseId]?.shortName ?? courseId,
        added: added..sort(byStart),
        changed: changed
          ..sort(
            (ChangedLesson a, ChangedLesson b) => byStart(a.after, b.after),
          ),
        removed: removed..sort(byStart),
        unchanged: unchanged,
        orphanedChanges: orphaned,
      ),
    );
  }

  diffs.sort((CourseDiff a, CourseDiff b) => a.shortName.compareTo(b.shortName));
  return ImportPreview(diffs);
}
