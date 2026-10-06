import 'package:meta/meta.dart';

import '../local_time.dart';
import '../recitation.dart';
import 'enums.dart';
import 'timetable.dart';

/// A lesson exactly as it should appear on one specific date.
///
/// This is what `resolveDay` produces and what every screen, the widget and the
/// reminder planner render. The weekly lesson it came from ([source]) and the
/// admin's override ([change]) are both kept, so the UI can show "204 → 311"
/// without having to look anything up again.
@immutable
final class ResolvedLesson {
  const ResolvedLesson({
    required this.key,
    required this.date,
    required this.start,
    required this.end,
    required this.subject,
    required this.type,
    this.room,
    this.building,
    this.teacher,
    this.notes,
    this.subgroup = Subgroup.all,
    this.source,
    this.change,
  });

  /// Stable for this lesson on this date. Used for list keys and for the ids of
  /// scheduled reminders, so re-planning replaces rather than duplicates.
  final String key;

  /// The date this resolution is for. Date-only.
  final DateTime date;

  final LocalTime start;
  final LocalTime end;
  final String subject;
  final LessonType type;
  final String? room;
  final String? building;
  final String? teacher;
  final String? notes;
  final int subgroup;

  /// The weekly lesson behind this. Null for an extra lesson.
  final Lesson? source;

  /// The admin's override for this date, when there is one.
  final LessonChange? change;

  // --- What the admin did -------------------------------------------------

  bool get isCancelled => change?.kind == ChangeKind.cancelled;
  bool get isExtra => change?.kind == ChangeKind.extra;
  bool get isModified => change?.kind == ChangeKind.modified;
  bool get hasChange => change != null;

  /// The admin's note, shown wherever the change is shown.
  String? get note => change?.note;

  /// A recitation: it is on the timetable, but attending is not required.
  bool get isRecitation => isRecitationNote(notes);

  // --- Before → after, for the amber chips --------------------------------

  LocalTime? get previousStart =>
      isModified && source != null && source!.start != start ? source!.start : null;

  LocalTime? get previousEnd =>
      isModified && source != null && source!.end != end ? source!.end : null;

  String? get previousRoom =>
      isModified && source != null && source!.room != room ? source!.room : null;

  String? get previousTeacher => isModified && source != null && source!.teacher != teacher
      ? source!.teacher
      : null;

  String? get previousSubject => isModified && source != null && source!.subject != subject
      ? source!.subject
      : null;

  bool get timeChanged => previousStart != null || previousEnd != null;

  // --- Where we are in the day --------------------------------------------

  DateTime get startsAt => start.onDate(date);
  DateTime get endsAt => end.onDate(date);

  Duration get duration => Duration(minutes: minutesBetween(start, end));

  /// A cancelled lesson is never "now", however the clock reads.
  bool isOngoing(DateTime now) =>
      !isCancelled && !now.isBefore(startsAt) && now.isBefore(endsAt);

  bool isPast(DateTime now) => !endsAt.isAfter(now);

  bool isUpcoming(DateTime now) => startsAt.isAfter(now);

  /// 0 at the start of the lesson, 1 at its end. Drives the Today ring.
  double progressAt(DateTime now) {
    final int total = duration.inSeconds;
    if (total <= 0) {
      return 1;
    }
    final int elapsed = now.difference(startsAt).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  ResolvedLesson copyWith({
    LocalTime? start,
    LocalTime? end,
    String? subject,
    LessonType? type,
    String? room,
    String? building,
    String? teacher,
    String? notes,
    LessonChange? change,
  }) => ResolvedLesson(
    key: key,
    date: date,
    start: start ?? this.start,
    end: end ?? this.end,
    subject: subject ?? this.subject,
    type: type ?? this.type,
    room: room ?? this.room,
    building: building ?? this.building,
    teacher: teacher ?? this.teacher,
    notes: notes ?? this.notes,
    subgroup: subgroup,
    source: source,
    change: change ?? this.change,
  );

  @override
  bool operator ==(Object other) =>
      other is ResolvedLesson &&
      other.key == key &&
      other.date == date &&
      other.start == start &&
      other.end == end &&
      other.subject == subject &&
      other.type == type &&
      other.room == room &&
      other.building == building &&
      other.teacher == teacher &&
      other.notes == notes &&
      other.subgroup == subgroup &&
      other.source == source &&
      other.change == change;

  @override
  int get hashCode => Object.hash(
    key,
    date,
    start,
    end,
    subject,
    type,
    room,
    building,
    teacher,
    notes,
    subgroup,
    source,
    change,
  );

  @override
  String toString() =>
      'ResolvedLesson($subject ${start.format()}–${end.format()}'
      '${isCancelled ? ' CANCELLED' : ''}${isExtra ? ' EXTRA' : ''})';
}

/// Why a day looks the way it does. Each one has its own illustration and words.
enum DayState {
  /// The semester hasn't started yet.
  beforeSemester,

  /// The semester is over.
  afterSemester,

  /// A university holiday. [ResolvedDay.holidayName] says which.
  holiday,

  /// Saturday or Sunday with nothing on.
  weekend,

  /// A weekday with nothing on.
  free,

  /// There are lessons.
  classes,
}

/// One day, fully resolved: the single thing every screen renders from.
@immutable
final class ResolvedDay {
  const ResolvedDay({
    required this.date,
    required this.state,
    required this.lessons,
    this.holidayName,
    this.weekNumber,
    this.oddWeek,
  });

  final DateTime date;
  final DayState state;

  /// Sorted by start time. Cancelled lessons are **kept** — they still show,
  /// struck through — so this is never a reason a lesson disappears.
  final List<ResolvedLesson> lessons;

  final String? holidayName;

  /// 1-based, counted from the week containing the semester start. Null outside
  /// the semester.
  final int? weekNumber;

  /// Null outside the semester.
  final bool? oddWeek;

  bool get hasLessons => lessons.isNotEmpty;

  /// Lessons that still count as happening — what "4 classes" means.
  Iterable<ResolvedLesson> get active =>
      lessons.where((ResolvedLesson l) => !l.isCancelled);

  int get activeCount => active.length;

  bool get hasChanges => lessons.any((ResolvedLesson l) => l.hasChange);

  /// The lesson happening right now, if any.
  ResolvedLesson? currentAt(DateTime now) {
    for (final ResolvedLesson lesson in lessons) {
      if (lesson.isOngoing(now)) {
        return lesson;
      }
    }
    return null;
  }

  /// The next lesson that hasn't started. Cancelled ones are skipped — a
  /// reminder must never name a cancelled class.
  ResolvedLesson? nextAfter(DateTime now) {
    for (final ResolvedLesson lesson in lessons) {
      if (!lesson.isCancelled && lesson.isUpcoming(now)) {
        return lesson;
      }
    }
    return null;
  }

  ResolvedLesson? get firstActive => active.isEmpty ? null : active.first;

  @override
  String toString() =>
      'ResolvedDay($date, ${state.name}, ${lessons.length} lessons)';
}
