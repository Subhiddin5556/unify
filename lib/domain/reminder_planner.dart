import 'package:meta/meta.dart';

import 'dates.dart';
import 'models/course.dart';
import 'models/resolved_day.dart';
import 'resolve_day.dart';
import 'timetable_data.dart';

/// Why a reminder is going to appear.
enum ReminderKind {
  /// The evening summary of tomorrow.
  dailySummary,

  /// Shortly before a class starts.
  beforeClass,
}

/// One notification that should be scheduled.
///
/// The planner produces facts, not sentences: what day, which lesson, how many
/// classes. The words are assembled by the notification service, where they can
/// be translated.
@immutable
final class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.kind,
    required this.at,
    required this.forDate,
    this.lesson,
    this.classCount = 0,
    this.firstLesson,
  });

  /// Stable for this reminder: re-planning replaces it rather than stacking a
  /// second copy on top. Android notification ids are 32-bit, so this is too.
  final int id;

  final ReminderKind kind;

  /// When it fires, in local wall-clock time.
  final DateTime at;

  /// The day it is about. For a summary that is *tomorrow*, not today.
  final DateTime forDate;

  /// The lesson, for [ReminderKind.beforeClass].
  final ResolvedLesson? lesson;

  /// How many classes [forDate] has, for [ReminderKind.dailySummary].
  final int classCount;

  /// The first class of [forDate], for [ReminderKind.dailySummary].
  final ResolvedLesson? firstLesson;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.kind == kind &&
      other.at == at &&
      other.forDate == forDate;

  @override
  int get hashCode => Object.hash(id, kind, at, forDate);

  @override
  String toString() =>
      'PlannedReminder(${kind.name} at $at'
      '${lesson == null ? '' : ', ${lesson!.subject}'})';
}

/// What a student has asked to be told, and when.
///
/// Mirrors the stored preferences without the domain having to know about
/// storage.
@immutable
final class ReminderPreferences {
  const ReminderPreferences({
    this.dailySummary = true,
    this.summaryHour = 20,
    this.summaryMinute = 0,
    this.beforeClass = true,
    this.minutesBefore = 10,
  });

  final bool dailySummary;
  final int summaryHour;
  final int summaryMinute;
  final bool beforeClass;
  final int minutesBefore;
}

/// Works out every local notification that should exist right now.
///
/// Readme §9: on every sync the app cancels and re-plans all local
/// notifications for the next seven days from the latest data. This is the pure
/// function that decides what those are — built on [resolveDay], so a reminder
/// can never mention a class that has been cancelled, moved or removed.
///
/// Nothing in the past is planned, so calling this twice a minute apart does not
/// resurrect a reminder that has already fired.
List<PlannedReminder> planReminders({
  required Course course,
  required int subgroup,
  required TimetableData data,
  required DateTime from,
  ReminderPreferences preferences = const ReminderPreferences(),
  int days = 7,
}) {
  final List<PlannedReminder> planned = <PlannedReminder>[];
  final DateTime today = Dates.only(from);

  for (int offset = 0; offset < days; offset++) {
    final DateTime date = Dates.addDays(today, offset);
    final ResolvedDay day = resolveDay(
      course: course,
      subgroup: subgroup,
      date: date,
      data: data,
    );

    // --- the evening summary, which is about *tomorrow* ---
    if (preferences.dailySummary) {
      final DateTime tomorrow = Dates.addDays(date, 1);
      final ResolvedDay next = resolveDay(
        course: course,
        subgroup: subgroup,
        date: tomorrow,
        data: data,
      );

      // Nothing on tomorrow means nothing to say tonight. A notification that
      // reads "no classes tomorrow" every Friday and Saturday is noise.
      if (next.activeCount > 0) {
        final DateTime at = DateTime(
          date.year,
          date.month,
          date.day,
          preferences.summaryHour,
          preferences.summaryMinute,
        );
        if (at.isAfter(from)) {
          planned.add(
            PlannedReminder(
              id: _id(ReminderKind.dailySummary, tomorrow, null),
              kind: ReminderKind.dailySummary,
              at: at,
              forDate: tomorrow,
              classCount: next.activeCount,
              firstLesson: next.firstActive,
            ),
          );
        }
      }
    }

    // --- before each class ---
    if (preferences.beforeClass) {
      for (final ResolvedLesson lesson in day.lessons) {
        // `active` skips cancelled lessons, which is the whole point: a
        // reminder must never name a class that is not happening.
        if (lesson.isCancelled) {
          continue;
        }
        final DateTime at = lesson.startsAt.subtract(
          Duration(minutes: preferences.minutesBefore),
        );
        if (!at.isAfter(from)) {
          continue;
        }
        planned.add(
          PlannedReminder(
            id: _id(ReminderKind.beforeClass, date, lesson.key),
            kind: ReminderKind.beforeClass,
            at: at,
            forDate: date,
            lesson: lesson,
          ),
        );
      }
    }
  }

  planned.sort((PlannedReminder a, PlannedReminder b) => a.at.compareTo(b.at));
  return List<PlannedReminder>.unmodifiable(planned);
}

/// A stable 31-bit id for a reminder.
///
/// Deterministic, so re-planning with the same inputs produces the same ids and
/// the platform replaces rather than duplicates. FNV-1a, masked to 31 bits
/// because Android notification ids are signed 32-bit.
int _id(ReminderKind kind, DateTime date, String? lessonKey) {
  final String seed = '${kind.name}|${Dates.key(date)}|${lessonKey ?? ''}';
  var hash = 0x811c9dc5;
  for (final int unit in seed.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
  }
  return hash & 0x7FFFFFFF;
}
