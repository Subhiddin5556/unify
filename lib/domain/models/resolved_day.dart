import 'package:meta/meta.dart';

import '../local_time.dart';
import 'attendance.dart';
import 'dated_lesson.dart';
import 'enums.dart';

/// A lesson exactly as it should appear on one specific date.
///
/// This is what `resolveDay` produces and what every screen, the home screen
/// widget and the reminder planner render. The portal lesson it came from is
/// kept as [source], so a screen can reach the register — or what the last sync
/// changed — without looking anything up again.
@immutable
final class ResolvedLesson {
  const ResolvedLesson({
    required this.key,
    required this.date,
    required this.start,
    required this.end,
    required this.subject,
    required this.type,
    this.courseCode,
    this.typeLabel,
    this.room,
    this.teacher,
    this.isShared = false,
    this.isRecitation = false,
    this.attendance,
    this.source,
  });

  /// Stable for this lesson on this date. Used for list keys and for the ids of
  /// scheduled reminders, so re-planning replaces rather than duplicates.
  final String key;

  /// The date this resolution is for. Date-only.
  final DateTime date;

  final LocalTime start;
  final LocalTime end;

  /// `Culturology`.
  final String subject;

  /// `SS 201`, when the subject has a code.
  final String? courseCode;

  final LessonType type;

  /// The portal's own short label, read only when [type] is
  /// [LessonType.other].
  final String? typeLabel;

  final String? room;
  final String? teacher;

  /// Several groups in the room together.
  final bool isShared;

  /// On the timetable, but attending is not required.
  final bool isRecitation;

  /// What the register says about this lesson.
  final AttendanceMark? attendance;

  /// The portal lesson behind this.
  final DatedLesson? source;

  // --- what the register says ----------------------------------------------

  AttendanceStatus get status =>
      attendance?.status ?? AttendanceStatus.notMarked;

  bool get isMarked => status.isMarked;

  /// The teacher's note, when they left one.
  String? get note => attendance?.note;

  // --- what changed in the last sync ---------------------------------------

  /// Dropped from the timetable since the last sync. It still shows, struck
  /// through, because a class disappearing silently is worse than a class
  /// cancelled loudly.
  bool get isCancelled => source?.isCancelled ?? false;

  /// Added since the last sync.
  bool get isNew => source?.isNew ?? false;

  bool get hasChange => source?.hasChanged ?? false;

  String? get previousRoom => source?.previousRoom;
  LocalTime? get previousStart => source?.previousStart;
  bool get timeChanged => previousStart != null;

  // --- where we are in the day ---------------------------------------------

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

  @override
  bool operator ==(Object other) =>
      other is ResolvedLesson &&
      other.key == key &&
      other.date == date &&
      other.start == start &&
      other.end == end &&
      other.subject == subject &&
      other.courseCode == courseCode &&
      other.type == type &&
      other.typeLabel == typeLabel &&
      other.room == room &&
      other.teacher == teacher &&
      other.isShared == isShared &&
      other.isRecitation == isRecitation &&
      other.attendance == attendance &&
      other.source == source;

  @override
  int get hashCode => Object.hashAll(<Object?>[
    key,
    date,
    start,
    end,
    subject,
    courseCode,
    type,
    typeLabel,
    room,
    teacher,
    isShared,
    isRecitation,
    attendance,
    source,
  ]);

  @override
  String toString() =>
      'ResolvedLesson($subject ${start.format()}–${end.format()}'
      '${isCancelled ? ' CANCELLED' : ''})';
}

/// Why a day looks the way it does. Each one has its own illustration and words.
enum DayState {
  /// The semester hasn't started yet.
  beforeSemester,

  /// The semester is over.
  afterSemester,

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
    this.weekNumber,
  });

  final DateTime date;
  final DayState state;

  /// Sorted by start time. Cancelled lessons are **kept** — they still show,
  /// struck through — so this is never a reason a lesson disappears.
  final List<ResolvedLesson> lessons;

  bool get hasLessons => lessons.isNotEmpty;

  /// 1-based, counted from the week containing the semester start. Null outside
  /// the semester.
  final int? weekNumber;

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
