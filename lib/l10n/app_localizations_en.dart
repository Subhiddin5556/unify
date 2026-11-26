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
  String get weekBackToToday => 'Today';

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
  String get privacyOpen => 'Privacy policy';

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
  String todayAllPresent(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of $total marked present',
      one: '1 of 1 marked present',
    );
    return '$_temp0';
  }

  @override
  String todayMissedCount(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of $total missed',
      one: '1 of $total missed',
    );
    return '$_temp0';
  }

  @override
  String todayPartlyMarked(int marked, int total) {
    return '$marked of $total marked so far';
  }

  @override
  String get todayNothingMarked => 'Nothing marked yet';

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
  String get settingsContact => 'Contact developer';

  @override
  String contactBody(String version, String platform) {
    return 'Hi,\n\n\n—\nUnify $version · $platform';
  }

  @override
  String get contactNoMailApp =>
      'No mail app set up. The address is on your clipboard.';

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
  String get notifyOptional => 'A recitation — attendance is not required';

  @override
  String notifyRoomSuffix(String room) {
    return ', $room';
  }

  @override
  String get notifyTestTitle => 'Notifications are working';

  @override
  String get notifyTestBody => 'This is what a reminder looks like.';

  @override
  String get widgetThen => 'Then';

  @override
  String get widgetToday => 'Today';

  @override
  String get widgetMinutesLeftOne => '1 min left';

  @override
  String get widgetMinutesLeftMany => '%d min left';

  @override
  String get widgetEndingNow => 'Ending now';

  @override
  String get widgetUntilTime => 'until %s';

  @override
  String get widgetFirstLessonOne => 'First lesson in 1 min';

  @override
  String get widgetFirstLessonMany => 'First lesson in %d min';

  @override
  String get widgetFirstLessonAt => 'First lesson at %s';

  @override
  String get widgetBreakOne => 'Break · 1 min';

  @override
  String get widgetBreakMany => 'Break · %d min';

  @override
  String get widgetNextUp => 'Next: %s';

  @override
  String get widgetDoneForToday => 'Done for today 🎉';

  @override
  String get widgetNoLessonsToday => 'No lessons today';

  @override
  String get widgetNothingComing => 'Nothing coming up';

  @override
  String get typeExam => 'Exam';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInUsername => 'Username';

  @override
  String get signInPassword => 'Password';

  @override
  String get signInAction => 'Sign in';

  @override
  String get signInNoSuchUser => 'No account found with this username';

  @override
  String get signInWrongPassword => 'Incorrect password';

  @override
  String get signInEnterUsername => 'Enter your username';

  @override
  String get signInEnterPassword => 'Enter your password';

  @override
  String get signInOffline =>
      'No connection. Check your internet and try again.';

  @override
  String get signInPortalSilent =>
      'The portal isn\'t answering. Your details are fine — try again in a minute.';

  @override
  String get signInBlocked =>
      'The portal turned Unify away, not you. Try again in a minute.';

  @override
  String get signInNoKey => 'Couldn\'t sign in. Please try again.';

  @override
  String get signInShowPassword => 'Show password';

  @override
  String get signInHidePassword => 'Hide password';

  @override
  String signInConsent(String terms, String privacy) {
    return 'By continuing, you agree to our $terms and $privacy.';
  }

  @override
  String get signInTermsLink => 'Terms of Service';

  @override
  String get signInPrivacyLink => 'Privacy Policy';

  @override
  String get signInLegalFailed =>
      'Couldn’t open the page. Check your connection and try again.';

  @override
  String get signInStaySignedIn => 'Stay signed in';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String get settingsSignOutBody => 'You will have to sign in again.';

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
  String get profileStudentId => 'Student ID';

  @override
  String get profileSpeciality => 'Speciality';

  @override
  String get profileCourse => 'Course';

  @override
  String get profileCopied => 'Copied';

  @override
  String get profilePhoto => 'Profile photo';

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
  String get absencesScreenTitle => 'Absences';

  @override
  String absencesSubjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count missed',
      one: '1 missed',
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
  String get absenceGood => 'Good attendance — keep it up.';

  @override
  String get absenceExceeded => 'You are over the limit.';

  @override
  String get absenceBarred =>
      'Critical: you are at risk of being barred from exams.';

  @override
  String get skipOpen => 'How many can I miss';

  @override
  String get skipScreenTitle => 'Absences left';

  @override
  String skipRemaining(String count) {
    return '$count left';
  }

  @override
  String skipRemainingOf(int limit) {
    return 'of $limit allowed this semester';
  }

  @override
  String get skipSpent =>
      'Nothing left. Every absence from here is past the limit.';

  @override
  String skipOverBy(String count) {
    return 'You are $count past the limit.';
  }

  @override
  String skipAffordableDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'That is $count more full days off',
      one: 'That is 1 more full day off',
      zero: 'Not one more full day off',
    );
    return '$_temp0';
  }

  @override
  String get absencesBySubjectTitle => 'By subject';

  @override
  String absencesEveryOne(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count lessons',
      one: 'The one lesson',
    );
    return '$_temp0';
  }

  @override
  String absencesSubjectOf(int total) {
    return 'of $total lessons';
  }

  @override
  String get skipPaceTitle => 'A pace that lasts';

  @override
  String get skipPaceNone => 'Nothing left to spend';

  @override
  String skipPaceDaily(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons a day',
      one: '1 lesson a day',
    );
    return '$_temp0';
  }

  @override
  String get skipPaceNearlyDaily => 'Nearly 1 lesson a day';

  @override
  String skipPaceEvery(int days) {
    return '1 lesson every $days teaching days';
  }

  @override
  String get skipPaceAll => 'Every lesson left';

  @override
  String skipPaceUntilSemester(String date) {
    return 'until the semester ends on $date';
  }

  @override
  String get skipNothingAhead => 'No more lessons ahead';

  @override
  String get skipNothingAheadSub =>
      'There is nothing further on the timetable the portal has published.';

  @override
  String get settingsTestBlockedIos =>
      'iOS is blocking notifications for Unify. Turn them on in Settings → Notifications → Unify.';

  @override
  String get updateBlockedTitle => 'Unify needs updating';

  @override
  String get updateBlockedBody =>
      'This version can no longer read your timetable correctly. Updating takes a moment and nothing of yours is lost.';

  @override
  String updateVersions(String installed, String needed) {
    return 'You have $installed. Unify needs $needed.';
  }

  @override
  String get updateAction => 'Update Unify';

  @override
  String get updateHintAndroid => 'Open Google Play and update Unify.';

  @override
  String get updateHintIos => 'Open the App Store and update Unify.';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableBody(String version) {
    return 'Unify $version is out.';
  }

  @override
  String get updateLater => 'Later';

  @override
  String get termsOpen => 'Terms of Use';

  @override
  String get tabGrades => 'Grades';

  @override
  String get gradesTitle => 'Grades';

  @override
  String gradesSummary(String courses, String credits) {
    return '$courses courses · $credits credits';
  }

  @override
  String get gradesOfHundred => 'of 100';

  @override
  String get gradesPassFail => 'Pass / fail';

  @override
  String get gradesEarned => 'earned';

  @override
  String get gradesLost => 'lost';

  @override
  String get gradesAhead => 'still ahead';

  @override
  String get gradesSoFar => 'of 100 so far';

  @override
  String gradesCeiling(String open, String max, String min) {
    return '$open points are still ahead of you. Full marks on the rest finishes on $max; nothing finishes on $min.';
  }

  @override
  String gradesWeight(String percent) {
    return '$percent% of the course';
  }

  @override
  String get gradesNotGraded => 'not graded';

  @override
  String gradesToPlayFor(String points) {
    return '$points pts to play for';
  }

  @override
  String gradesContributes(String points) {
    return '+$points pts';
  }

  @override
  String gradesScoreOf(String score, String max) {
    return '$score / $max';
  }

  @override
  String get gradesNothingYet => 'No marks yet';

  @override
  String get gradesUnavailableTitle => 'Marks are not available yet';

  @override
  String get gradesUnavailableBody => 'Try again later.';

  @override
  String gradesSummaryCredits(String credits) {
    return '$credits credits';
  }

  @override
  String get gradesSortAttention => 'Needs work';

  @override
  String get gradesSortAZ => 'A–Z';

  @override
  String gradesCanReach(String max) {
    return 'can still reach $max';
  }

  @override
  String gradesAbsences(String absent) {
    return '$absent absences in this course';
  }

  @override
  String get planTitle => 'Study plan';

  @override
  String get planOpen => 'Study plan';

  @override
  String get planSubtitle => 'Every semester of the degree';

  @override
  String planSemester(String number) {
    return 'Semester $number';
  }

  @override
  String get planGpaNone => 'A GPA appears once a course finishes.';

  @override
  String get planInProgress => 'IP';

  @override
  String get planPass => 'PASS';

  @override
  String gradesMarkArrived(String component, String course) {
    return '$component is out for $course';
  }

  @override
  String gradesMarkArrivedBody(String score, String max, String points) {
    return '$score / $max — $points points of the course.';
  }

  @override
  String gradesMarksArrived(String count) {
    return '$count new marks';
  }

  @override
  String get gradesChannelName => 'New marks';

  @override
  String get gradesChannelBody => 'When a mark appears on the portal.';

  @override
  String get settingsMarkAlerts => 'New marks';

  @override
  String get settingsMarkAlertsBody => 'Tell me when a mark appears.';

  @override
  String get gradesNothingYetBody =>
      'They appear here as soon as your teachers publish them.';
}
