import '../../data/notification_preferences.dart';
import '../../domain/models.dart';
import '../../domain/reminder_planner.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import 'notification_service.dart';

/// Keeps the scheduled reminders equal to what the timetable currently says.
///
/// Readme §9: on every sync — app open or resume, a push arriving, or the
/// background task — cancel everything and re-plan the next seven days from the
/// latest data. Doing it wholesale is what guarantees a reminder never outlives
/// the lesson it was about.
class ReminderScheduler {
  const ReminderScheduler(this._notifications);

  final NotificationService _notifications;

  /// Re-plans and reschedules. Cheap enough to call on every resume.
  Future<void> reschedule({
    required Course course,
    required int subgroup,
    required TimetableData data,
    required NotificationPrefs prefs,
    required DateTime now,
    required L l10n,
  }) async {
    final List<PlannedReminder> plan = planReminders(
      course: course,
      subgroup: subgroup,
      data: data,
      from: now,
      preferences: ReminderPreferences(
        dailySummary: prefs.dailySummary,
        summaryHour: prefs.summaryTime.hour,
        summaryMinute: prefs.summaryTime.minute,
        beforeClass: prefs.beforeClass,
        minutesBefore: prefs.minutesBefore,
      ),
    );
    await _notifications.apply(plan, l10n);
  }

  /// Leaving a course, or switching both reminders off, should leave nothing
  /// behind on the clock.
  Future<void> clear() => _notifications.cancelAll();
}
