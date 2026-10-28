import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'dates.dart';
import 'models/dated_lesson.dart';

/// What one sync changed.
enum ScheduleChangeKind { added, removed, moved }

@immutable
final class ScheduleChange {
  const ScheduleChange({required this.kind, required this.lesson});

  final ScheduleChangeKind kind;

  /// The lesson as it is now — or, for [ScheduleChangeKind.removed], as it was
  /// when it was last on the timetable.
  final DatedLesson lesson;

  DateTime get date => lesson.date;

  @override
  bool operator ==(Object other) =>
      other is ScheduleChange && other.kind == kind && other.lesson == lesson;

  @override
  int get hashCode => Object.hash(kind, lesson);

  @override
  String toString() => 'ScheduleChange(${kind.name}, $lesson)';
}

/// Compares a fresh sync against the one before it.
///
/// A portal reply only ever describes how things are *now*. Nothing in it says
/// a class was cancelled or moved, so the only way the app can tell a student
/// what changed is to remember what it was told last time and compare. That is
/// what this does, and it is the one place the app ever invents the word
/// "cancelled".
///
/// Returns the fresh lessons annotated with what happened to them, plus the
/// list of changes worth telling someone about:
///
/// * a slot that is gone is **kept**, struck through, until its day is over;
/// * a slot that is new is marked as new;
/// * a lesson whose room or time moved carries where it used to be;
/// * anything already in the past is left alone, because a change to last
///   Tuesday is not news.
///
/// [from] is today. Nothing before it is reported, and nothing before it is
/// carried forward.
({List<DatedLesson> lessons, List<ScheduleChange> changes}) scheduleDiff({
  required List<DatedLesson> previous,
  required List<DatedLesson> fresh,
  required DateTime from,
}) {
  final DateTime today = Dates.only(from);

  final Map<String, DatedLesson> before = <String, DatedLesson>{
    for (final DatedLesson lesson in previous)
      if (!lesson.isCancelled) lesson.slotKey: lesson,
  };
  final Map<String, DatedLesson> after = <String, DatedLesson>{
    for (final DatedLesson lesson in fresh) lesson.slotKey: lesson,
  };

  // A ghost from an earlier sync: already reported, already struck through. It
  // is carried forward while its day is still ahead, but it must never be
  // compared against or reported a second time — and it is dropped the moment
  // the lesson comes back, or the day would show the class twice, once alive
  // and once struck through.
  final List<DatedLesson> ghosts = <DatedLesson>[
    for (final DatedLesson lesson in previous)
      if (lesson.isCancelled &&
          !lesson.date.isBefore(today) &&
          !after.containsKey(lesson.slotKey))
        lesson,
  ];

  // The very first sync tells us nothing about change: every lesson is new
  // because the app has never seen any of them.
  final bool isFirstSync = before.isEmpty;

  final List<ScheduleChange> changes = <ScheduleChange>[];
  final Map<String, DatedLesson> annotated = Map<String, DatedLesson>.of(after);

  final List<DatedLesson> appeared = <DatedLesson>[
    for (final MapEntry<String, DatedLesson> entry in after.entries)
      if (!before.containsKey(entry.key)) entry.value,
  ];
  final List<DatedLesson> vanished = <DatedLesson>[
    for (final MapEntry<String, DatedLesson> entry in before.entries)
      if (!after.containsKey(entry.key)) entry.value,
  ];

  // A lesson moved to another time is a different slot, so it arrives here as
  // one gone and one appeared. Pairing them back up is what turns "Chemistry
  // cancelled, Chemistry added" into "Chemistry moved to 10:20", which is the
  // same fact told usefully.
  final Set<String> paired = <String>{};
  for (final DatedLesson gone in vanished) {
    final DatedLesson? moved = appeared.firstWhereOrNull(
      (DatedLesson candidate) =>
          !paired.contains(candidate.slotKey) &&
          Dates.sameDay(candidate.date, gone.date) &&
          candidate.subject == gone.subject &&
          candidate.courseCode == gone.courseCode,
    );
    if (moved == null) {
      continue;
    }
    paired.add(moved.slotKey);
    paired.add(gone.slotKey);
    final DatedLesson withHistory = moved.copyWith(
      previousStart: moved.start == gone.start ? null : gone.start,
      previousRoom: moved.room == gone.room ? null : gone.room,
    );
    annotated[moved.slotKey] = withHistory;
    if (!moved.date.isBefore(today)) {
      changes.add(
        ScheduleChange(kind: ScheduleChangeKind.moved, lesson: withHistory),
      );
    }
  }

  if (!isFirstSync) {
    for (final DatedLesson lesson in appeared) {
      if (paired.contains(lesson.slotKey)) {
        continue;
      }
      final DatedLesson marked = lesson.copyWith(isNew: true);
      annotated[lesson.slotKey] = marked;
      if (!lesson.date.isBefore(today)) {
        changes.add(
          ScheduleChange(kind: ScheduleChangeKind.added, lesson: marked),
        );
      }
    }
  }

  final List<DatedLesson> cancelled = <DatedLesson>[];
  for (final DatedLesson lesson in vanished) {
    if (paired.contains(lesson.slotKey) || lesson.date.isBefore(today)) {
      continue;
    }
    final DatedLesson marked = lesson.copyWith(isCancelled: true);
    cancelled.add(marked);
    changes.add(
      ScheduleChange(kind: ScheduleChangeKind.removed, lesson: marked),
    );
  }

  // A slot that stayed put but changed room or teacher.
  for (final MapEntry<String, DatedLesson> entry in after.entries) {
    final DatedLesson? was = before[entry.key];
    if (was == null || was.sameContentAs(entry.value)) {
      continue;
    }
    if (was.room == entry.value.room) {
      // The teacher or the kind of lesson changed. Worth carrying, not worth
      // a notification: a student needs the room and the time.
      continue;
    }
    final DatedLesson marked = entry.value.copyWith(previousRoom: was.room);
    annotated[entry.key] = marked;
    if (!entry.value.date.isBefore(today)) {
      changes.add(
        ScheduleChange(kind: ScheduleChangeKind.moved, lesson: marked),
      );
    }
  }

  final List<DatedLesson> lessons = <DatedLesson>[
    ...annotated.values,
    ...ghosts,
    ...cancelled,
  ];
  lessons.sort((DatedLesson a, DatedLesson b) {
    final int byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.start.compareTo(b.start);
  });

  changes.sort((ScheduleChange a, ScheduleChange b) {
    final int byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.lesson.start.compareTo(b.lesson.start);
  });

  return (
    lessons: List<DatedLesson>.unmodifiable(lessons),
    changes: List<ScheduleChange>.unmodifiable(changes),
  );
}

/// How many changes the "what changed" list keeps. More than a screenful of
/// them is a timetable being rebuilt, not news.
const int kMaxChangesKept = 30;

/// The "what changed" list, across syncs rather than only the last one.
///
/// The app syncs every time it is opened, so a student who looks once a day
/// would otherwise be shown whatever the 09:05 sync found and never the
/// 09:00 one. Changes are kept while the day they affect is still ahead, and
/// dropped the moment it is over: that a Tuesday class moved is not worth
/// saying on Wednesday.
List<ScheduleChange> changesWorthKeeping({
  required List<ScheduleChange> previous,
  required List<ScheduleChange> fresh,
  required DateTime at,
}) {
  final List<ScheduleChange> kept = <ScheduleChange>[
    for (final ScheduleChange change in previous)
      if (!change.lesson.date.isBefore(Dates.only(at))) change,
  ];

  final Set<String> seen = <String>{
    for (final ScheduleChange change in kept)
      '${change.kind.name}|${change.lesson.slotKey}',
  };
  for (final ScheduleChange change in fresh) {
    if (seen.add('${change.kind.name}|${change.lesson.slotKey}')) {
      kept.add(change);
    }
  }

  kept.sort((ScheduleChange a, ScheduleChange b) {
    final int byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.lesson.start.compareTo(b.lesson.start);
  });
  return List<ScheduleChange>.unmodifiable(
    kept.length > kMaxChangesKept ? kept.sublist(0, kMaxChangesKept) : kept,
  );
}
