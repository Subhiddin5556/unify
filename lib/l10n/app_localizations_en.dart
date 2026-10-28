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
  String get tabToday => 'Today';

  @override
  String get tabWeek => 'Week';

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
  String get labelTime => 'Time';

  @override
  String get labelDate => 'Date';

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
  String get settingsAbout => 'About';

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
  String get signInNoKey =>
      'This build has no portal key, so the portal refuses every request. Rebuild with ./build.sh — a plain flutter run or an Xcode Run leaves the key out.';

  @override
  String get signInShowPassword => 'Show password';

  @override
  String get signInHidePassword => 'Hide password';

  @override
  String get signInStaySignedIn => 'Stay signed in';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String get settingsSignOutBody =>
      'Your timetable and marks are removed from this phone. Signing in again brings them back.';

  @override
  String get lessonAdded => 'Added';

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
  String get attendanceHeading => 'Attendance';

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
  String get marksUnavailable => 'Not available yet';

  @override
  String get tabProfile => 'Profile';

  @override
  String get profileTitle => 'Profile';

  @override
  String get tabUpdates => 'Updates';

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
  String absenceOutOf(String used, int limit) {
    return '$used / $limit';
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
  String absencesOfLessons(String missed, int total) {
    return '$missed of $total';
  }

  @override
  String get absencesLessonsLabel => 'Lessons missed';

  @override
  String get absencesTitle => 'Absences this semester';

  @override
  String get absencesScreenTitle => 'Absences';

  @override
  String absencesSubjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons',
      one: '1 lesson',
    );
    return '$_temp0';
  }

  @override
  String get absencesNone => 'Nothing missed.';

  @override
  String get absencesNoneSub =>
      'Every lesson a teacher has marked, you were at.';

  @override
  String absencesUndated(int total, int dated) {
    return 'The portal counts $total this semester. $dated of them are on lessons it has dated; the rest are not in the timetable it sends.';
  }

  @override
  String get back => 'Back';

  @override
  String get absencesOpen => 'Which lessons';

  @override
  String get absenceWatch => 'Watch your attendance';

  @override
  String get absenceBarred =>
      'Critical: you are at risk of being barred from exams.';
}
