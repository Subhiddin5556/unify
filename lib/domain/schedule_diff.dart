import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'dates.dart';
import 'models/dated_lesson.dart';

/// What one sync changed.
enum ScheduleChangeKind { added, removed, moved }

@immutable
final class ScheduleChange {
  const ScheduleChange({
    required this.kind,
    required this.lesson,
    this.publishedOn,
  });

  final ScheduleChangeKind kind;

  /// The lesson as it is now — or, for [ScheduleChangeKind.removed], as it was
  /// when it was last on the timetable.
  final DatedLesson lesson;

  /// The day this was published, as far as anything on this phone can tell:
  /// the day a sync first found it.
  ///
  /// The portal cannot say when the registry changed something. A reply only
  /// ever describes how the timetable is *now* — there is no "effective from"
  /// in it, and no revision history behind it — so the day the app first saw a
  /// change is the only publication date that exists. It is what
  /// [changesWorthKeeping] ages news out by, and it is kept in the cache, so a
  /// change announced on Monday is still a Monday change when the app is
  /// opened on Wednesday.
  ///
  /// Null for a change read from a cache written before they were stamped.
  final DateTime? publishedOn;

  DateTime get date => lesson.date;

  @override
  bool operator ==(Object other) =>
      other is ScheduleChange &&
      other.kind == kind &&
      other.lesson == lesson &&
      other.publishedOn == publishedOn;

  @override
  int get hashCode => Object.hash(kind, lesson, publishedOn);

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
/// * an annotation already made is **carried forward**, so a change reads as a
///   change until its day is over rather than until the next sync;
/// * a day that has already happened is **frozen**: it keeps the timetable the
///   app recorded for it, and only the register goes on filling in.
///
/// [recordedFrom] is the first day that record covers — the start of the
/// semester the reply describes. Anything recorded before it is let go, so
/// that a phone does not carry every term it has ever synced; null bounds
/// nothing, which is all a reply with no semester in it leaves the app with.
///
/// [from] is today, and it is the line those last two rules are drawn at. A
/// change the portal has published since the last sync takes effect from today
/// forward; it does not reach back and rewrite the days a student has already
/// lived through. Nothing in a reply dates a revision, so the day a sync finds
/// one is the day it was published as far as the app can know — and that is
/// the day it starts from.
({List<DatedLesson> lessons, List<ScheduleChange> changes}) scheduleDiff({
  required List<DatedLesson> previous,
  required List<DatedLesson> fresh,
  required DateTime from,
  DateTime? recordedFrom,
}) {
  final DateTime today = Dates.only(from);
  bool hasHappened(DatedLesson lesson) => lesson.date.isBefore(today);

  // --- the days that are over ----------------------------------------------

  // Frozen. A reply that no longer matches what the app recorded for last
  // Tuesday is not a correction of last Tuesday: it is a change published
  // today, and today is where it takes effect. What the student was shown on
  // the day stands, so a timetable they planned a week around does not quietly
  // rewrite itself behind them.
  //
  // The register is the exception, and has to be — see
  // [DatedLesson.recordedWith].
  final Map<String, DatedLesson> happened = <String, DatedLesson>{
    for (final DatedLesson lesson in fresh)
      if (hasHappened(lesson)) lesson.slotKey: lesson,
  };

  final List<DatedLesson> history = <DatedLesson>[];
  final Set<String> recorded = <String>{};
  for (final DatedLesson lesson in previous) {
    // A class dropped before its day arrived did not happen, and its day is
    // now over: the strike-through has said everything it had to say.
    if (!hasHappened(lesson) || lesson.isCancelled) {
      continue;
    }
    // Before the semester the portal is now describing: a term that is done
    // with. Frozen is not the same as kept forever — without this the app
    // would carry every semester a student has ever synced, and last year's
    // absences would turn up on this year's list.
    if (recordedFrom != null &&
        lesson.date.isBefore(Dates.only(recordedFrom))) {
      continue;
    }
    recorded.add(lesson.slotKey);
    history.add(
      lesson.recordedWith((happened[lesson.slotKey] ?? lesson).attendance),
    );
  }
  // A lesson the portal has put on a day that is already over: a makeup class
  // entered late, or a register opened against something this phone never saw.
  // Taken, because an absence the app hides is one a student is never warned
  // about — and not announced, because a change to last Tuesday is not news.
  for (final MapEntry<String, DatedLesson> entry in happened.entries) {
    if (!recorded.contains(entry.key)) {
      history.add(entry.value);
    }
  }

  // --- today, and everything still to come ---------------------------------

  final Map<String, DatedLesson> before = <String, DatedLesson>{
    for (final DatedLesson lesson in previous)
      if (!hasHappened(lesson) && !lesson.isCancelled) lesson.slotKey: lesson,
  };
  final Map<String, DatedLesson> after = <String, DatedLesson>{
    for (final DatedLesson lesson in fresh)
      if (!hasHappened(lesson)) lesson.slotKey: lesson,
  };

  // A ghost from an earlier sync: already reported, already struck through. It
  // is carried forward while its day is still ahead, but it must never be
  // compared against or reported a second time — and it is dropped the moment
  // the lesson comes back, or the day would show the class twice, once alive
  // and once struck through.
  final List<DatedLesson> ghosts = <DatedLesson>[
    for (final DatedLesson lesson in previous)
      if (lesson.isCancelled &&
          !hasHappened(lesson) &&
          !after.containsKey(lesson.slotKey))
        lesson,
  ];

  // The app has nothing to compare the days ahead against, so nothing about
  // them can be a change: every lesson is new because it has never seen any of
  // them, which is not news — it is a timetable arriving.
  //
  // True of a first sign-in, and true again at the turn of a semester, when
  // every lesson on the phone is by then in the past and the next term's
  // timetable lands whole. Both are a timetable arriving, and neither is thirty
  // separate additions with a notification on top.
  final bool nothingToCompare = before.isEmpty;

  final List<ScheduleChange> changes = <ScheduleChange>[];
  void announce(ScheduleChangeKind kind, DatedLesson lesson) => changes.add(
    ScheduleChange(kind: kind, lesson: lesson, publishedOn: today),
  );

  // Every fresh row starts out carrying whatever an earlier sync wrote on the
  // same slot. Without that, a sync which finds nothing new wipes the
  // annotations: the room change announced at 09:00 lost its "204 → 311" at
  // 09:05, the moment the app was reopened and the fresh timetable was
  // compared against a stored copy that already agreed with it. The card on
  // Today kept the news and the day it was about stopped showing it, which is
  // the wrong way round. Anything that has moved *again* is re-annotated
  // below, against where it was this time rather than last time.
  final Map<String, DatedLesson> annotated = <String, DatedLesson>{
    for (final MapEntry<String, DatedLesson> entry in after.entries)
      entry.key: _carrying(entry.value, before[entry.key]),
  };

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
    announce(ScheduleChangeKind.moved, withHistory);
  }

  if (!nothingToCompare) {
    for (final DatedLesson lesson in appeared) {
      if (paired.contains(lesson.slotKey)) {
        continue;
      }
      final DatedLesson marked = lesson.copyWith(isNew: true);
      annotated[lesson.slotKey] = marked;
      announce(ScheduleChangeKind.added, marked);
    }
  }

  final List<DatedLesson> cancelled = <DatedLesson>[];
  for (final DatedLesson lesson in vanished) {
    if (paired.contains(lesson.slotKey)) {
      continue;
    }
    final DatedLesson marked = lesson.copyWith(isCancelled: true);
    cancelled.add(marked);
    announce(ScheduleChangeKind.removed, marked);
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
    // Onto whatever the slot is already carrying, so a lesson added last week
    // and moved this morning is both.
    final DatedLesson marked = (annotated[entry.key] ?? entry.value).copyWith(
      previousRoom: was.room,
    );
    annotated[entry.key] = marked;
    announce(ScheduleChangeKind.moved, marked);
  }

  final List<DatedLesson> lessons = <DatedLesson>[
    ...history,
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

/// A fresh row, carrying what an earlier sync wrote on the same slot.
///
/// Only while it still reads the same. A slot that has changed again is
/// annotated against this sync instead, by the loops that found the change.
DatedLesson _carrying(DatedLesson fresh, DatedLesson? recorded) =>
    recorded == null || !recorded.hasChanged
    ? fresh
    : fresh.copyWith(
        isNew: recorded.isNew,
        previousRoom: recorded.previousRoom,
        previousStart: recorded.previousStart,
      );

/// How many changes the "what changed" list keeps. More than a screenful of
/// them is a timetable being rebuilt, not news.
const int kMaxChangesKept = 30;

/// How long a change goes on being news after the day it was published.
///
/// A week. Dropping a change once the day it is about is over is the right
/// rule for tomorrow's lesson and the wrong one for the exam five weeks off:
/// a room change published on 17 November would otherwise sit on Today until
/// Christmas, long after the last student to care had read it. News ages out,
/// and what it changed is by then simply the timetable.
const Duration kChangesStayNewsFor = Duration(days: 7);

/// The "what changed" list, across syncs rather than only the last one.
///
/// The app syncs every time it is opened, so a student who looks once a day
/// would otherwise be shown whatever the 09:05 sync found and never the
/// 09:00 one. A change is kept while the day it affects is still ahead **and**
/// while it is still news, and dropped the moment either runs out: that a
/// Tuesday class moved is not worth saying on Wednesday.
List<ScheduleChange> changesWorthKeeping({
  required List<ScheduleChange> previous,
  required List<ScheduleChange> fresh,
  required DateTime at,
}) {
  final DateTime today = Dates.only(at);

  // Keyed, and in insertion order, so a change that has happened again lands
  // on top of the one it supersedes instead of beside it.
  //
  // It used to be a list and a set of keys, which kept the *older* of two
  // changes to the same slot: a room moved 204 → 311 on Monday and 311 → 410
  // on Wednesday left Wednesday's arrow on the lesson and Monday's in the
  // list, so the two said different things about the same class.
  final Map<String, ScheduleChange> kept = <String, ScheduleChange>{
    for (final ScheduleChange change in previous)
      if (!change.lesson.date.isBefore(today) && _isStillNews(change, today))
        '${change.kind.name}|${change.lesson.slotKey}': change,
  };
  for (final ScheduleChange change in fresh) {
    final String key = '${change.kind.name}|${change.lesson.slotKey}';
    final ScheduleChange? already = kept[key];
    // The same change, found again by a later sync — which happens on every
    // sync until the day it is about is over. It keeps the day it was first
    // seen: stamping it again each time would make it news for ever, and
    // ageing out is the only thing that ever takes it off the list.
    if (already != null && already.lesson == change.lesson) {
      continue;
    }
    kept[key] = change;
  }

  final List<ScheduleChange> ordered = kept.values.toList();
  ordered.sort((ScheduleChange a, ScheduleChange b) {
    final int byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.lesson.start.compareTo(b.lesson.start);
  });
  return List<ScheduleChange>.unmodifiable(
    ordered.length > kMaxChangesKept
        ? ordered.sublist(0, kMaxChangesKept)
        : ordered,
  );
}

/// Whether a change is still news on [today].
///
/// A change out of a cache written before they were stamped has no day to
/// count from, and is kept until the day it is about is over — which is the
/// only rule that ever applied to it.
bool _isStillNews(ScheduleChange change, DateTime today) {
  final DateTime? published = change.publishedOn;
  return published == null ||
      Dates.between(published, today) <= kChangesStayNewsFor.inDays;
}
