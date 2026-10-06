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
  String get lessonExtra => 'Extra class';

  @override
  String get lessonOptional => 'Optional';

  @override
  String get lessonOptionalBody => 'A recitation. Attendance is not required.';

  @override
  String get searchTitle => 'Search';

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
  String get periodKindHoliday => 'Holiday';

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
  String get settingsCourseUnavailable => 'Your course couldn\'t be loaded.';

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
  String get settingsVersion => 'Version';

  @override
  String get settingsDesignGallery => 'Design gallery';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionMore => 'More';

  @override
  String get actionLess => 'Less';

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

  @override
  String get adminTabDashboard => 'Dashboard';

  @override
  String get adminTabTimetable => 'Timetable';

  @override
  String get adminTabCourses => 'Courses';

  @override
  String get adminTabMore => 'More';

  @override
  String get adminExit => 'Exit admin mode';

  @override
  String get adminLastPublished => 'Last published';

  @override
  String get adminNeverPublished => 'Nothing published yet';

  @override
  String adminCourseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count courses',
      one: '1 course',
    );
    return '$_temp0';
  }

  @override
  String adminActiveStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students in the last 30 days',
      one: '1 student in the last 30 days',
    );
    return '$_temp0';
  }

  @override
  String get adminQuickActions => 'Quick actions';

  @override
  String get adminImportTimetable => 'Import timetable';

  @override
  String get adminOneDayChange => 'One-day change';

  @override
  String get adminNewAnnouncement => 'New announcement';

  @override
  String get adminAnnouncements => 'Announcements';

  @override
  String get adminEditAnnouncement => 'Edit announcement';

  @override
  String get adminAnnouncementSaved => 'Announcement updated';

  @override
  String get adminAnnouncementDeleted => 'Announcement withdrawn';

  @override
  String get adminDeleteAnnouncement => 'Withdraw announcement';

  @override
  String get adminDeleteAnnouncementBody =>
      'It disappears from every student’s Updates. This cannot be undone.';

  @override
  String get adminNoAnnouncements => 'Nothing sent yet.';

  @override
  String get adminAnnouncementEveryone => 'Everyone';

  @override
  String adminAnnouncementCourses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count courses',
      one: '1 course',
    );
    return '$_temp0';
  }

  @override
  String get adminPreviewAsStudent => 'Preview as student';

  @override
  String get adminPreviewEyebrow => 'Preview';

  @override
  String get adminPreviewExit => 'Done';

  @override
  String get adminRecentActivity => 'Recent activity';

  @override
  String get adminNewCourse => 'New course';

  @override
  String get adminCourseShortName => 'Short name';

  @override
  String get adminCourseShortNameHint => 'CS-2A';

  @override
  String get adminCourseTitle => 'Full name';

  @override
  String get adminCourseTitleHint => 'Computer Science · Year 2 · Group A';

  @override
  String get adminCourseHasSubgroups => 'Splits into subgroups';

  @override
  String get adminCourseCustomCode => 'Choose the code myself';

  @override
  String get adminCourseCode => 'Join code';

  @override
  String get adminCopyCode => 'Copy code';

  @override
  String get adminShareCode => 'Share code';

  @override
  String get adminRegenerateCode => 'New code';

  @override
  String get adminRegenerateWarning =>
      'The old code stops working straight away. Students who already joined stay joined.';

  @override
  String get adminArchiveCourse => 'Archive';

  @override
  String get adminUnarchiveCourse => 'Bring back';

  @override
  String get adminArchived => 'Archived';

  @override
  String adminStudentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students',
      one: '1 student',
      zero: 'No students yet',
    );
    return '$_temp0';
  }

  @override
  String get adminCodeCopied => 'Code copied';

  @override
  String get adminNoCourses => 'No courses yet.';

  @override
  String get adminNoCoursesSub =>
      'Create one, then share its code with the group.';

  @override
  String get adminPickCourse => 'Choose a course';

  @override
  String get adminAddLesson => 'Add lesson';

  @override
  String get adminEditLesson => 'Edit lesson';

  @override
  String get adminDeleteLesson => 'Delete lesson';

  @override
  String get adminDuplicateLesson => 'Duplicate to another day';

  @override
  String get adminScopeQuestion => 'What should this change?';

  @override
  String adminScopeOnlyDate(String date) {
    return 'Only $date';
  }

  @override
  String get adminScopeEveryWeek => 'Every week';

  @override
  String get adminFieldSubject => 'Subject';

  @override
  String get adminFieldType => 'Type';

  @override
  String get adminFieldRoom => 'Room';

  @override
  String get adminFieldBuilding => 'Building';

  @override
  String get adminFieldTeacher => 'Teacher';

  @override
  String get adminFieldNotes => 'Notes';

  @override
  String get adminFieldWeek => 'Week';

  @override
  String get adminFieldSubgroup => 'Subgroup';

  @override
  String get adminFieldDay => 'Day';

  @override
  String get adminFieldStart => 'Starts';

  @override
  String get adminFieldEnd => 'Ends';

  @override
  String adminBellPeriod(int number) {
    return 'Period $number';
  }

  @override
  String get adminCustomTime => 'Custom time';

  @override
  String get adminWeekAll => 'Every week';

  @override
  String get adminWeekOdd => 'Odd weeks';

  @override
  String get adminWeekEven => 'Even weeks';

  @override
  String get adminChangeTitle => 'One-day change';

  @override
  String get adminChangeCancel => 'Cancel the class';

  @override
  String get adminChangeRoom => 'Change the room';

  @override
  String get adminChangeTime => 'Change the time';

  @override
  String get adminChangeTeacher => 'Change the teacher';

  @override
  String get adminChangeExtra => 'Add an extra class';

  @override
  String get adminChangeNote => 'Note for students';

  @override
  String get adminChangeNoteHint => 'Say why, in one line.';

  @override
  String get adminPublishAndNotify => 'Publish & notify';

  @override
  String get adminChangePublished => 'Published';

  @override
  String get adminPickDate => 'Date';

  @override
  String get adminPickLesson => 'Lesson';

  @override
  String get adminNoLessonsThatDay => 'No lessons that day.';

  @override
  String get adminImportTitle => 'Import timetable';

  @override
  String get adminImportChooseFile => 'Choose a file';

  @override
  String get adminImportFromSheets => 'Sync from Google Sheets';

  @override
  String get adminImportGetTemplate => 'Get the template';

  @override
  String get adminImportSheetsNote =>
      'Google can take a few minutes to refresh a published sheet after you edit it.';

  @override
  String get adminImportSheetsLink => 'Google Sheets link';

  @override
  String get adminImportSheetsLinkHint => 'Paste the Publish to web → CSV link';

  @override
  String adminImportErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problems to fix',
      one: '1 problem to fix',
    );
    return '$_temp0';
  }

  @override
  String adminImportWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things to check',
      one: '1 thing to check',
    );
    return '$_temp0';
  }

  @override
  String get adminImportNoChanges => 'Nothing would change.';

  @override
  String get adminImportCreateCourses => 'Create these courses';

  @override
  String adminImportUnknownCourses(String names) {
    return '$names are not courses yet.';
  }

  @override
  String adminPreviewAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count added',
      one: '1 added',
    );
    return '$_temp0';
  }

  @override
  String adminPreviewChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changed',
      one: '1 changed',
    );
    return '$_temp0';
  }

  @override
  String adminPreviewRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count removed',
      one: '1 removed',
    );
    return '$_temp0';
  }

  @override
  String adminPreviewUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unchanged',
      one: '1 unchanged',
    );
    return '$_temp0';
  }

  @override
  String adminPreviewOrphans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count one-day changes will be removed with them',
      one: '1 one-day change will be removed with it',
    );
    return '$_temp0';
  }

  @override
  String get adminNotifyStudents => 'Notify students';

  @override
  String get adminPublish => 'Publish';

  @override
  String get adminPublished => 'Timetable published';

  @override
  String get adminAnnouncementTitle => 'New announcement';

  @override
  String get adminAnnouncementHeading => 'Title';

  @override
  String get adminAnnouncementBody => 'Message';

  @override
  String get adminAnnouncementAudience => 'Who sees it';

  @override
  String get adminAudienceEveryone => 'Everyone';

  @override
  String get adminAudienceSelected => 'Selected courses';

  @override
  String get adminAnnouncementSent => 'Announcement sent';

  @override
  String get adminSend => 'Send';

  @override
  String get adminSemester => 'Semester';

  @override
  String get adminSemesterName => 'Name';

  @override
  String get adminSemesterStart => 'Starts';

  @override
  String get adminSemesterEnd => 'Ends';

  @override
  String get adminWeek1Parity => 'Week 1 is';

  @override
  String get adminHolidays => 'Holidays';

  @override
  String get adminAddHoliday => 'Add holiday';

  @override
  String get adminHolidayName => 'Name';

  @override
  String get adminBellSchedule => 'Bell schedule';

  @override
  String get adminHistory => 'History';

  @override
  String get adminRestore => 'Restore';

  @override
  String get adminRestoreConfirm => 'Republish this timetable?';

  @override
  String get adminRestoreConfirmBody =>
      'It goes through the same check and preview as any other publish.';

  @override
  String get adminRestored => 'Timetable restored';

  @override
  String get adminNoHistory => 'Nothing published yet.';

  @override
  String get adminChangeAdminCode => 'Change admin code';

  @override
  String get adminNewAdminCode => 'New admin code';

  @override
  String get adminAdminCodeRule =>
      'At least 12 characters. Every other admin device is signed out.';

  @override
  String get adminAdminCodeChanged => 'Admin code changed';

  @override
  String get adminGoogleSheets => 'Google Sheets';

  @override
  String get actionSave => 'Save';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionAdd => 'Add';

  @override
  String importRowPrefix(int row, String message) {
    return 'Row $row: $message';
  }

  @override
  String get importMissingHeader =>
      'this file has no heading row. The first row should name the columns — course, day, start, end, subject.';

  @override
  String importMissingColumn(String column) {
    return 'the file has no “$column” column.';
  }

  @override
  String get importNoRows => 'the file has headings but no lessons under them.';

  @override
  String importMissingValue(String column) {
    return '“$column” is empty, and it is required.';
  }

  @override
  String importUnknownDay(String value) {
    return '“$value” is not a day. Use Monday to Sunday, Mon to Sun, or 1 to 7.';
  }

  @override
  String importBadTime(String value, String column) {
    return '“$value” is not a time. Write it as 08:00.';
  }

  @override
  String importEndBeforeStart(String end, String start) {
    return 'end time $end is before start time $start.';
  }

  @override
  String importInvalidWeek(String value) {
    return '“$value” is not a week. Use all, odd or even.';
  }

  @override
  String importInvalidSubgroup(String value) {
    return '“$value” is not a subgroup. Use all, 1 or 2.';
  }

  @override
  String importUnknownCourse(String value) {
    return 'there is no course called “$value”.';
  }

  @override
  String importOverlap(String subject, String other, int otherRow) {
    return '$subject overlaps $other, on row $otherRow.';
  }

  @override
  String importTooLong(String subject) {
    return '$subject runs for more than four hours. Check the end time.';
  }

  @override
  String importDuplicate(int otherRow) {
    return 'this is the same lesson as row $otherRow.';
  }

  @override
  String importOffBellSchedule(String start, String end) {
    return '$start–$end does not match any period in the bell schedule.';
  }

  @override
  String get adminDuplicateTo => 'Copy to these days';

  @override
  String adminDuplicated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copied to $count days',
      one: 'Copied to 1 day',
    );
    return '$_temp0';
  }

  @override
  String get adminEditBellSchedule => 'Edit periods';

  @override
  String get adminAddPeriod => 'Add a period';

  @override
  String get adminBellSaved => 'Bell schedule saved';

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
  String get batteryHelpOpenSettings => 'Open battery settings';

  @override
  String get batteryHelpExactAlarms => 'Allow exact timing';

  @override
  String get batteryHelpExactAlarmsNote =>
      'Without this, Android may deliver reminders a few minutes late.';

  @override
  String get widgetNothingComing => 'Nothing coming up';
}
