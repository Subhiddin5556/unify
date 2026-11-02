import '../../domain/models.dart';
import '../../domain/reminder_planner.dart';
import '../../l10n/app_localizations.dart';

/// What a reminder actually says.
///
/// Pure: a [PlannedReminder] and the strings in, a title and a body out. It
/// lives apart from `NotificationService` because that class cannot be built
/// in a test without a plugin, and the wording is the half most worth testing.
/// A reminder is four seconds on a lock screen, and whatever it fails to say
/// there it does not say at all.
abstract final class ReminderWording {
  static String title(PlannedReminder reminder, L l10n) =>
      switch (reminder.kind) {
        ReminderKind.dailySummary => l10n.notifySummaryTitle(
          reminder.classCount,
        ),
        ReminderKind.beforeClass => l10n.notifyBeforeClassTitle(
          reminder.lesson?.subject ?? '',
          reminder.at.difference(reminder.lesson!.startsAt).inMinutes.abs(),
        ),
      };

  static String body(PlannedReminder reminder, L l10n) =>
      switch (reminder.kind) {
        ReminderKind.dailySummary => l10n.notifySummaryBody(
          reminder.firstLesson?.start.format() ?? '',
          reminder.firstLesson?.subject ?? '',
          _roomSuffix(reminder.firstLesson, l10n),
        ),
        ReminderKind.beforeClass => _beforeClass(reminder.lesson, l10n),
      };

  /// Where the class is — unless it is a recitation, which says so first.
  ///
  /// The order is the whole point. This arrives ten minutes before the hour,
  /// collapsed to a single line of body, and the student reading it is
  /// deciding whether to walk to the building at all. "Attendance is not
  /// required" answers that question; the room answers the next one, and the
  /// room is the half that can afford to be cut off.
  ///
  /// The timetable has said this for a while — the row carries an "Optional"
  /// chip and the sheet explains it — but only to somebody who opened the app.
  /// A reminder is the one place the app speaks first, so it is the place
  /// where saying it matters most.
  static String _beforeClass(ResolvedLesson? lesson, L l10n) {
    if (lesson?.isRecitation ?? false) {
      return '${l10n.notifyOptional}${_roomSuffix(lesson, l10n)}';
    }
    return _roomName(lesson, l10n);
  }

  /// ", Room 204" — or nothing at all, rather than a dangling comma.
  static String _roomSuffix(ResolvedLesson? lesson, L l10n) {
    final String name = _roomName(lesson, l10n);
    return name.isEmpty ? '' : l10n.notifyRoomSuffix(name);
  }

  /// The same rule the lesson row uses: a bare number takes the word "Room", a
  /// room that already names itself does not.
  static String _roomName(ResolvedLesson? lesson, L l10n) {
    final String trimmed = (lesson?.room ?? '').trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final bool isBareNumber =
        !trimmed.contains(' ') && trimmed.contains(RegExp('[0-9]'));
    return isBareNumber ? l10n.roomNumber(trimmed) : trimmed;
  }
}
