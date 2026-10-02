// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Unify';

  @override
  String get tagline => 'Know what\'s now. Know what\'s next.';

  @override
  String get welcomeTitle => 'Enter your course code';

  @override
  String get welcomeSubtitle => 'Your admin shares this with your group.';

  @override
  String get actionContinue => 'Continue';

  @override
  String get codeNoMatch => 'That code doesn\'t match any course.';

  @override
  String get codeRateLimited => 'Too many tries. Try again in 15 minutes.';

  @override
  String get tabToday => 'Today';

  @override
  String get tabWeek => 'Week';

  @override
  String get tabUpdates => 'Updates';

  @override
  String get tabSettings => 'Settings';

  @override
  String get eyebrowNow => 'Now';

  @override
  String get eyebrowNext => 'Next';

  @override
  String get eyebrowTomorrow => 'Tomorrow';

  @override
  String get eyebrowAdmin => 'Admin';

  @override
  String get lessonCancelled => 'Cancelled';

  @override
  String get typeLecture => 'Lecture';

  @override
  String get typeSeminar => 'Seminar';

  @override
  String get typeLab => 'Lab';

  @override
  String get typePractice => 'Practice';

  @override
  String get typeOther => 'Other';

  @override
  String roomNumber(String room) {
    return 'Room $room';
  }

  @override
  String breakMinutes(int minutes) {
    return '$minutes min break';
  }

  @override
  String changeArrow(String from, String to) {
    return '$from → $to';
  }

  @override
  String get lessonExtra => 'Extra class';

  @override
  String timeRange(String start, String end) {
    return '$start–$end';
  }

  @override
  String countdownMinutes(int minutes) {
    return 'in $minutes min';
  }

  @override
  String countdownHoursMinutes(int hours, int minutes) {
    return 'in $hours h $minutes min';
  }

  @override
  String get minutesShort => 'min';

  @override
  String get doneForToday => 'You\'re done for today';

  @override
  String tomorrowFirstAt(String time, String subject) {
    return 'Tomorrow at $time · $subject';
  }

  @override
  String get subgroupTitle => 'Which subgroup are you in?';

  @override
  String get subgroupSubtitle =>
      'Your group splits for labs and language classes.';

  @override
  String get subgroupWhole => 'The whole group';

  @override
  String subgroupNumbered(int number) {
    return 'Subgroup $number';
  }

  @override
  String get notificationsIntroTitle => 'Know before it happens';

  @override
  String get notificationsIntroBody =>
      'Unify sends a summary of tomorrow each evening, and a reminder shortly before each class. If something changes, you hear about it straight away.';

  @override
  String get notificationsIntroPreviewTitle => 'Tomorrow: 4 classes';

  @override
  String get notificationsIntroPreviewBody =>
      'First at 08:00 · Linear Algebra, Room 204';

  @override
  String get notificationsTurnOn => 'Turn on notifications';

  @override
  String get notificationsNotNow => 'Not now';

  @override
  String get adminUnlocked => 'Admin mode';

  @override
  String weekPill(int number, String parity) {
    return 'Week $number · $parity';
  }

  @override
  String get parityOdd => 'Odd';

  @override
  String get parityEven => 'Even';

  @override
  String tomorrowSummary(int count, String time, String subject) {
    return '$count classes · first at $time · $subject';
  }

  @override
  String tomorrowOne(String time, String subject) {
    return '1 class · $time · $subject';
  }

  @override
  String get tomorrowNone => 'No classes tomorrow. Sleep in.';

  @override
  String get emptyFreeDay => 'Nothing on today.';

  @override
  String get emptyFreeDaySub => 'A good day to get ahead.';

  @override
  String get emptyWeekend => 'No classes this weekend.';

  @override
  String get emptyWeekendSub => 'Enjoy it.';

  @override
  String get emptyHolidaySub => 'No classes today.';

  @override
  String get emptyBeforeSemester => 'The semester hasn\'t started yet.';

  @override
  String get emptyBeforeSemesterSub =>
      'Your timetable appears as soon as it does.';

  @override
  String get emptyAfterSemester => 'The semester is over.';

  @override
  String get emptyAfterSemesterSub => 'Nothing more is scheduled.';

  @override
  String get dayNoLessons => 'Nothing on this day.';

  @override
  String get timeTravelTitle => 'Time travel';

  @override
  String get timeTravelSubtitle => 'Demo only. See the app at another moment.';

  @override
  String get timeTravelNow => 'Back to now';

  @override
  String get timeTravelMorning => 'Early morning';

  @override
  String get timeTravelDuringClass => 'During a class';

  @override
  String get timeTravelEvening => 'Evening';

  @override
  String get timeTravelWeekend => 'Weekend';

  @override
  String get timeTravelHoliday => 'Holiday';

  @override
  String timeTravelActive(String time) {
    return 'Showing $time';
  }

  @override
  String get labelTime => 'Time';

  @override
  String get labelRoom => 'Room';

  @override
  String get labelBuilding => 'Building';

  @override
  String get labelTeacher => 'Teacher';

  @override
  String get labelNotes => 'Notes';

  @override
  String get labelChange => 'What changed';

  @override
  String get updatesEmpty => 'Nothing new.';

  @override
  String get updatesEmptySub => 'Changes and announcements appear here.';

  @override
  String get updatesToday => 'Today';

  @override
  String get updatesYesterday => 'Yesterday';

  @override
  String get settingsCourse => 'Course';

  @override
  String get settingsSubgroup => 'Subgroup';

  @override
  String get settingsLeaveCourse => 'Leave course';

  @override
  String get settingsLeaveConfirmTitle => 'Leave this course?';

  @override
  String get settingsLeaveConfirmBody =>
      'You\'ll need the course code to join again.';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsDailySummary => 'Daily summary';

  @override
  String get settingsSummaryTime => 'Time';

  @override
  String get settingsBeforeClass => 'Before class';

  @override
  String settingsMinutesBefore(int minutes) {
    return '$minutes min';
  }

  @override
  String get settingsTestNotification => 'Send a test notification';

  @override
  String get settingsBatteryHelp => 'Notifications not arriving?';

  @override
  String get settingsNotificationsFooter =>
      'Reminders are planned from the latest timetable every time the app syncs, so they never mention a cancelled class.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsDesignGallery => 'Design gallery';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionLeave => 'Leave';

  @override
  String get settingsRemindMe => 'Remind me';

  @override
  String get offlineJustNow => 'Offline · updated just now';

  @override
  String offlineMinutes(int minutes) {
    return 'Offline · updated $minutes min ago';
  }

  @override
  String offlineHours(int hours) {
    return 'Offline · updated $hours h ago';
  }

  @override
  String offlineDays(int days) {
    return 'Offline · updated $days d ago';
  }

  @override
  String get offlineUnknown => 'Offline';
}
