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
  String get tabToday => 'Today';

  @override
  String get tabWeek => 'Week';

  @override
  String get tabSettings => 'Settings';

  @override
  String get eyebrowNow => 'Now';

  @override
  String get eyebrowNext => 'Next';

  @override
  String get eyebrowTomorrow => 'Tomorrow';

  @override
  String get periodStartsToday => 'Starts today';

  @override
  String get periodStartsTomorrow => 'Starts tomorrow';

  @override
  String periodStartsInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Starts in $days days',
      one: 'Starts in 1 day',
    );
    return '$_temp0';
  }

  @override
  String periodNowWeek(int week, int weeks) {
    return 'Week $week of $weeks';
  }

  @override
  String get periodNow => 'Now';

  @override
  String get periodPrepare => 'Good time to start revising.';

  @override
  String get periodBreakBody => 'No classes are scheduled.';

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
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min break',
      one: '1 min break',
    );
    return '$_temp0';
  }

  @override
  String changeArrow(String from, String to) {
    return '$from → $to';
  }

  @override
  String get lessonOptional => 'Optional';

  @override
  String get lessonOptionalBody => 'A recitation. Attendance is not required.';

  @override
  String get searchHint => 'Subject, teacher or room';

  @override
  String get searchPrompt => 'Find a class in the next four weeks.';

  @override
  String searchNothing(String query) {
    return 'Nothing matches “$query”.';
  }

  @override
  String get searchNothingSub =>
      'Try a subject, a teacher\'s name or a room number.';

  @override
  String get searchOpen => 'Open search';

  @override
  String get periodKindOrientation => 'Orientation';

  @override
  String get periodKindMidterm => 'Midterm';

  @override
  String get periodKindExams => 'Exams';

  @override
  String get periodKindReview => 'Wrap-up';

  @override
  String get periodKindBreak => 'Break';

  @override
  String periodRange(String start, String end) {
    return '$start – $end';
  }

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
  String tomorrowSummary(int count, String time, String subject) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classes · first at $time · $subject',
      one: '1 class · $time · $subject',
    );
    return '$_temp0';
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
  String get emptyBeforeSemester => 'The semester hasn\'t started yet.';

  @override
  String get emptyBeforeSemesterSub =>
      'Your timetable appears as soon as it does.';

  @override
  String get emptyAfterSemester => 'The semester is over.';

  @override
  String get emptyAfterSemesterSub => 'Nothing more is scheduled.';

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
  String timeTravelActive(String time) {
    return 'Showing $time';
  }

  @override
  String get labelTime => 'Time';

  @override
  String get labelRoom => 'Room';

  @override
  String get labelTeacher => 'Teacher';

  @override
  String get labelChange => 'What changed';

  @override
  String get settingsCourse => 'Course';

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
  String get settingsTestSent => 'Sent. Check your notifications.';

  @override
  String get settingsTestBlocked =>
      'Android is blocking notifications for Unify. Turn them on in Settings → Apps → Unify → Notifications.';

  @override
  String get settingsTestFailed =>
      'Couldn\'t send it. Reopen Unify and try again.';

  @override
  String get settingsBatteryHelp => 'Notifications not arriving?';

  @override
  String get settingsNotificationsFooter =>
      'Reminders are planned from the latest timetable every time the app syncs, so they never mention a cancelled class.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsDesignGallery => 'Design gallery';

  @override
  String get actionCancel => 'Cancel';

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

  @override
  String get actionSave => 'Save';

  @override
  String get channelSummary => 'Daily summary';

  @override
  String get channelSummaryDescription =>
      'An evening summary of tomorrow\'s classes.';

  @override
  String get channelReminders => 'Class reminders';

  @override
  String get channelRemindersDescription =>
      'A reminder shortly before each class.';

  @override
  String get channelChanges => 'Changes & announcements';

  @override
  String get channelChangesDescription =>
      'Timetable changes and messages from your admin.';

  @override
  String notifySummaryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tomorrow: $count classes',
      one: 'Tomorrow: 1 class',
    );
    return '$_temp0';
  }

  @override
  String notifySummaryBody(String time, String subject, String room) {
    return 'First at $time · $subject$room';
  }

  @override
  String notifyBeforeClassTitle(String subject, int minutes) {
    return '$subject in $minutes min';
  }

  @override
  String notifyRoomSuffix(String room) {
    return ', $room';
  }

  @override
  String get notifyTestTitle => 'Notifications are working';

  @override
  String get notifyTestBody => 'This is what a reminder looks like.';

  @override
  String get batteryHelpTitle => 'Notifications not arriving?';

  @override
  String get batteryHelpIntro =>
      'Some phones stop apps running in the background to save power, which also stops reminders. Find your phone below and allow Unify to run.';

  @override
  String get batteryHelpGeneric => 'Most phones';

  @override
  String get batteryHelpGenericSteps =>
      'Settings → Apps → Unify → Battery → Unrestricted.';

  @override
  String get batteryHelpXiaomi => 'Xiaomi, Redmi and POCO';

  @override
  String get batteryHelpXiaomiSteps =>
      'Settings → Apps → Manage apps → Unify. Turn on Autostart, and set Battery saver to No restrictions.';

  @override
  String get batteryHelpSamsung => 'Samsung';

  @override
  String get batteryHelpSamsungSteps =>
      'Settings → Battery → Background usage limits. Make sure Unify is not in Sleeping apps or Deep sleeping apps.';

  @override
  String get batteryHelpHuawei => 'Huawei and Honor';

  @override
  String get batteryHelpHuaweiSteps =>
      'Settings → Battery → App launch. Switch Unify to Manage manually and turn on all three options.';

  @override
  String get batteryHelpOppo => 'Oppo, Realme and OnePlus';

  @override
  String get batteryHelpOppoSteps =>
      'Settings → Battery → App battery usage → Unify. Turn on Allow background activity and Allow auto launch.';

  @override
  String get batteryHelpVivo => 'Vivo and iQOO';

  @override
  String get batteryHelpVivoSteps =>
      'Settings → Battery → High background power consumption. Allow Unify, then turn on Autostart for it.';

  @override
  String get batteryHelpExactAlarms => 'Allow exact timing';

  @override
  String get batteryHelpExactAlarmsNote =>
      'Without this, Android may deliver reminders a few minutes late.';

  @override
  String get widgetNothingComing => 'Nothing coming up';

  @override
  String get typeExam => 'Exam';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInSubtitle =>
      'Use the same username and password as the student portal.';

  @override
  String get signInUsername => 'Username';

  @override
  String get signInPassword => 'Password';

  @override
  String get signInAction => 'Sign in';

  @override
  String get signInWrongDetails => 'That username and password didn\'t work.';

  @override
  String get signInOffline =>
      'No connection. Try again when you\'re back online.';

  @override
  String get signInBlocked => 'Unify can\'t reach the portal right now.';

  @override
  String get signInShowPassword => 'Show password';

  @override
  String get signInHidePassword => 'Hide password';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsSignedInAs => 'Signed in as';

  @override
  String get settingsGroup => 'Group';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String get settingsSignOutBody =>
      'Your timetable and marks are removed from this phone. Signing in again brings them back.';

  @override
  String get tabCourses => 'Courses';

  @override
  String get lessonAdded => 'Added';

  @override
  String get lessonSharedGroups => 'With other groups';

  @override
  String get statusPresent => 'Present';

  @override
  String get statusAbsent => 'Absent';

  @override
  String get statusLate => 'Late';

  @override
  String get statusExcused => 'Excused';

  @override
  String get statusNotMarked => 'Not marked';

  @override
  String get lessonRegister => 'Register';

  @override
  String get coursesTitle => 'Courses';

  @override
  String get coursesEmptyTitle => 'No subjects yet';

  @override
  String get coursesEmptyBody =>
      'When the portal publishes your semester, your subjects appear here.';

  @override
  String get attendanceHeading => 'Attendance';

  @override
  String attendanceAttended(int percent) {
    return '$percent% attended';
  }

  @override
  String attendanceOf(int attended, int expected) {
    return '$attended of $expected classes';
  }

  @override
  String attendanceMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count missed',
      one: '1 missed',
    );
    return '$_temp0';
  }

  @override
  String attendanceUnmarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count not marked yet',
      one: '1 not marked yet',
    );
    return '$_temp0';
  }

  @override
  String get attendanceNothingYet => 'Nothing marked yet';

  @override
  String get attendanceTooEarly => 'Too early to mean much';

  @override
  String get marksHeading => 'Marks';

  @override
  String get changesTitle => 'What changed';

  @override
  String changesMany(int count) {
    return '$count changes to your timetable';
  }

  @override
  String get changeRemoved => 'No longer on the timetable';

  @override
  String get changeMoved => 'Moved';

  @override
  String get changeAdded => 'Added to your timetable';

  @override
  String get settingsProgramme => 'Programme';

  @override
  String get settingsStudentNumber => 'Student number';

  @override
  String weekNumberPill(int number) {
    return 'Week $number';
  }

  @override
  String examCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exams',
      one: '1 exam',
    );
    return '$_temp0';
  }

  @override
  String get periodKindTeaching => 'Teaching';

  @override
  String get timeTravelExams => 'Exam week';

  @override
  String get marksUnavailable => 'Not available yet';

  @override
  String get marksUnavailableBody =>
      'The portal does not publish marks to the app yet. When it does, they appear here.';

  @override
  String get attendanceOverall => 'This semester';

  @override
  String attendanceAcross(int subjects, int marked) {
    return '$subjects subjects · $marked classes marked';
  }

  @override
  String get tabProfile => 'Profile';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileCourses => 'Enrolled courses';

  @override
  String get profileNoCourses => 'No subjects yet';

  @override
  String attendanceCounts(int present, int absent, int late, int excused) {
    return '$present present · $absent absent · $late late · $excused excused';
  }

  @override
  String attendanceUnmarkedOf(int unmarked, int total) {
    return '$unmarked of $total not marked yet';
  }

  @override
  String attendancePortalPercent(int percent, int total) {
    return 'Portal: $percent% of all $total';
  }

  @override
  String profileYear(String year) {
    return 'Year $year';
  }

  @override
  String get attendanceOverall2 => 'Overall attendance';

  @override
  String get attendanceLowTitle => 'Your attendance is getting low';

  @override
  String get attendanceCriticalTitle => 'Attendance critically low';

  @override
  String get attendanceCriticalBody =>
      'You risk being barred from exams. Talk to your dean’s office.';

  @override
  String attendanceOfExpected(int attended, int expected) {
    return '$attended of $expected classes attended';
  }

  @override
  String get tabUpdates2 => 'Updates';

  @override
  String get updatesTitle => 'Updates';

  @override
  String get updatesEmptyTitle => 'Nothing new';

  @override
  String get updatesEmptyBody =>
      'Announcements from the university appear here.';

  @override
  String get updatesUnavailableTitle => 'Not available yet';

  @override
  String get updatesUnavailableBody =>
      'The portal does not publish announcements to the app yet. When it does, they appear here.';

  @override
  String get updatesLinkFailed => 'That link wouldn\'t open.';

  @override
  String get profileActive => 'Active';

  @override
  String profileSpeciality(String value) {
    return 'Speciality: $value';
  }

  @override
  String profileCourse(String value) {
    return 'Course: $value';
  }

  @override
  String get absenceHoursTitle => 'Absence hours this semester';

  @override
  String get absenceLessonsTitle => 'Classes missed this semester';

  @override
  String absenceOutOf(String used, int limit) {
    return '$used / $limit';
  }

  @override
  String absenceOfExpected(int missed, int expected) {
    return '$missed of $expected';
  }

  @override
  String absenceApproaching(int limit) {
    return 'Warning: you are approaching the critical threshold of $limit absence hours.';
  }

  @override
  String absenceAtLimit(int used, int limit) {
    return 'You are at $used of $limit absence hours. Past the limit you can be barred from exams.';
  }

  @override
  String get gpaTitle => 'GPA';

  @override
  String get gradesCardTitle => 'Grades';

  @override
  String get gradesGpaUnavailable =>
      'The portal does not publish grades or GPA to the app yet. When it does, they appear here.';

  @override
  String get gpaCurrent => 'Current semester';

  @override
  String get gpaCumulative => 'Cumulative';

  @override
  String gpaOutOf(String scale) {
    return 'out of $scale';
  }

  @override
  String get gradesNoneYet => 'Nothing marked yet';

  @override
  String gradesWeightShare(int percent) {
    return '$percent% of the subject';
  }

  @override
  String gradesOutOf(String score, String max) {
    return '$score of $max';
  }

  @override
  String get gradesAwaited => 'Not marked yet';

  @override
  String get absencesTitle => 'Absences this semester';

  @override
  String get absenceWatch => 'Watch your attendance';

  @override
  String get absenceBarred =>
      'Critical: you are at risk of being barred from exams.';
}
