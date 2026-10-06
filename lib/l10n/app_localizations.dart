import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The application name. Not translated.
  ///
  /// In en, this message translates to:
  /// **'Unify'**
  String get appName;

  /// Shown under the app name on the About screen.
  ///
  /// In en, this message translates to:
  /// **'Know what\'s now. Know what\'s next.'**
  String get tagline;

  /// Heading on the code entry screen.
  ///
  /// In en, this message translates to:
  /// **'Enter your course code'**
  String get welcomeTitle;

  /// Explains where a student gets their code.
  ///
  /// In en, this message translates to:
  /// **'Your admin shares this with your group.'**
  String get welcomeSubtitle;

  /// Primary button on the code entry screen.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// Shown when a typed code is not recognised.
  ///
  /// In en, this message translates to:
  /// **'That code doesn\'t match any course.'**
  String get codeNoMatch;

  /// Shown when too many codes have failed.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again in 15 minutes.'**
  String get codeRateLimited;

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get tabWeek;

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get tabUpdates;

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// Eyebrow over the class happening right now. Shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get eyebrowNow;

  /// Eyebrow over the class coming up. Shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get eyebrowNext;

  /// Eyebrow over tomorrow's summary card. Shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get eyebrowTomorrow;

  /// Eyebrow when a midterm or exam session begins today.
  ///
  /// In en, this message translates to:
  /// **'Starts today'**
  String get periodStartsToday;

  /// Eyebrow the day before one begins.
  ///
  /// In en, this message translates to:
  /// **'Starts tomorrow'**
  String get periodStartsTomorrow;

  /// Counts down to a midterm or exam session.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Starts in 1 day} other{Starts in {days} days}}'**
  String periodStartsInDays(int days);

  /// Which week of a running exam session or midterm this is.
  ///
  /// In en, this message translates to:
  /// **'Week {week} of {weeks}'**
  String periodNowWeek(int week, int weeks);

  /// Eyebrow while a period is running.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get periodNow;

  /// The line under an upcoming midterm or exam session.
  ///
  /// In en, this message translates to:
  /// **'Good time to start revising.'**
  String get periodPrepare;

  /// Explains an empty timetable during a break or wrap-up week.
  ///
  /// In en, this message translates to:
  /// **'No classes are scheduled.'**
  String get periodBreakBody;

  /// Pill shown in the header while admin mode is on. Shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get eyebrowAdmin;

  /// Label on a cancelled lesson.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get lessonCancelled;

  /// Lesson type.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get typeLecture;

  /// Lesson type.
  ///
  /// In en, this message translates to:
  /// **'Seminar'**
  String get typeSeminar;

  /// Lesson type.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get typeLab;

  /// Lesson type.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get typePractice;

  /// Lesson type.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get typeOther;

  /// A room, as shown in lesson details.
  ///
  /// In en, this message translates to:
  /// **'Room {room}'**
  String roomNumber(String room);

  /// The quiet line between two lessons on the day timeline.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 min break} other{{minutes} min break}}'**
  String breakMinutes(int minutes);

  /// A change chip: the old value, an arrow, the new value.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String changeArrow(String from, String to);

  /// Label on a lesson the admin added for one date.
  ///
  /// In en, this message translates to:
  /// **'Extra class'**
  String get lessonExtra;

  /// Chip on a recitation: attending it is not required.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get lessonOptional;

  /// Explains the Optional chip in the lesson detail sheet.
  ///
  /// In en, this message translates to:
  /// **'A recitation. Attendance is not required.'**
  String get lessonOptionalBody;

  /// Title of the timetable search screen.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// Placeholder in the search field, naming what can be found.
  ///
  /// In en, this message translates to:
  /// **'Subject, teacher or room'**
  String get searchHint;

  /// Shown before anything has been typed.
  ///
  /// In en, this message translates to:
  /// **'Find a class in the next four weeks.'**
  String get searchPrompt;

  /// Shown when a search has no results.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches “{query}”.'**
  String searchNothing(String query);

  /// Second line when a search has no results.
  ///
  /// In en, this message translates to:
  /// **'Try a subject, a teacher\'s name or a room number.'**
  String get searchNothingSub;

  /// Accessibility label on the magnifier in the Week top bar.
  ///
  /// In en, this message translates to:
  /// **'Open search'**
  String get searchOpen;

  /// Eyebrow on the Week banner for an orientation week.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get periodKindOrientation;

  /// Eyebrow on the Week banner for a midterm checkpoint.
  ///
  /// In en, this message translates to:
  /// **'Midterm'**
  String get periodKindMidterm;

  /// Eyebrow on the Week banner for the exam session.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get periodKindExams;

  /// Eyebrow on the Week banner for the end-of-session week.
  ///
  /// In en, this message translates to:
  /// **'Wrap-up'**
  String get periodKindReview;

  /// Eyebrow on the Week banner for the holidays between terms.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get periodKindBreak;

  /// Eyebrow on the Week banner for a public holiday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get periodKindHoliday;

  /// How long a period runs, as two dates.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String periodRange(String start, String end);

  /// A start and end time together.
  ///
  /// In en, this message translates to:
  /// **'{start}–{end}'**
  String timeRange(String start, String end);

  /// Countdown to the next class.
  ///
  /// In en, this message translates to:
  /// **'in {minutes} min'**
  String countdownMinutes(int minutes);

  /// Countdown to the next class when it is more than an hour away.
  ///
  /// In en, this message translates to:
  /// **'in {hours} h {minutes} min'**
  String countdownHoursMinutes(int hours, int minutes);

  /// Abbreviation under the number in the progress ring.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minutesShort;

  /// Hero card after the last class.
  ///
  /// In en, this message translates to:
  /// **'You\'re done for today'**
  String get doneForToday;

  /// Under 'You're done for today'.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow at {time} · {subject}'**
  String tomorrowFirstAt(String time, String subject);

  /// Heading on the subgroup picker.
  ///
  /// In en, this message translates to:
  /// **'Which subgroup are you in?'**
  String get subgroupTitle;

  /// Explains why subgroups exist.
  ///
  /// In en, this message translates to:
  /// **'Your group splits for labs and language classes.'**
  String get subgroupSubtitle;

  /// Subgroup option meaning no split.
  ///
  /// In en, this message translates to:
  /// **'The whole group'**
  String get subgroupWhole;

  /// A numbered subgroup option.
  ///
  /// In en, this message translates to:
  /// **'Subgroup {number}'**
  String subgroupNumbered(int number);

  /// Heading on the notifications explainer, shown before the Android permission prompt.
  ///
  /// In en, this message translates to:
  /// **'Know before it happens'**
  String get notificationsIntroTitle;

  /// Body of the notifications explainer.
  ///
  /// In en, this message translates to:
  /// **'Unify sends a summary of tomorrow each evening, and a reminder shortly before each class. If something changes, you hear about it straight away.'**
  String get notificationsIntroBody;

  /// Title in the small preview of an evening summary notification.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: 4 classes'**
  String get notificationsIntroPreviewTitle;

  /// Body in the small preview of an evening summary notification.
  ///
  /// In en, this message translates to:
  /// **'First at 08:00 · Linear Algebra, Room 204'**
  String get notificationsIntroPreviewBody;

  /// Primary button on the explainer.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notificationsTurnOn;

  /// Dismiss button on the explainer.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notificationsNotNow;

  /// Shown when the admin code is accepted.
  ///
  /// In en, this message translates to:
  /// **'Admin mode'**
  String get adminUnlocked;

  /// The small pill on Today, shown only when the course has odd/even lessons.
  ///
  /// In en, this message translates to:
  /// **'Week {number} · {parity}'**
  String weekPill(int number, String parity);

  /// Name of an odd week.
  ///
  /// In en, this message translates to:
  /// **'Odd'**
  String get parityOdd;

  /// Name of an even week.
  ///
  /// In en, this message translates to:
  /// **'Even'**
  String get parityEven;

  /// The Tomorrow card on Today.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class · {time} · {subject}} other{{count} classes · first at {time} · {subject}}}'**
  String tomorrowSummary(int count, String time, String subject);

  /// The Tomorrow card when tomorrow is empty.
  ///
  /// In en, this message translates to:
  /// **'No classes tomorrow. Sleep in.'**
  String get tomorrowNone;

  /// A weekday with no classes.
  ///
  /// In en, this message translates to:
  /// **'Nothing on today.'**
  String get emptyFreeDay;

  /// Second line on a free weekday.
  ///
  /// In en, this message translates to:
  /// **'A good day to get ahead.'**
  String get emptyFreeDaySub;

  /// Saturday or Sunday with nothing on.
  ///
  /// In en, this message translates to:
  /// **'No classes this weekend.'**
  String get emptyWeekend;

  /// Second line on an empty weekend.
  ///
  /// In en, this message translates to:
  /// **'Enjoy it.'**
  String get emptyWeekendSub;

  /// Second line under a holiday's name.
  ///
  /// In en, this message translates to:
  /// **'No classes today.'**
  String get emptyHolidaySub;

  /// Shown for dates before the semester begins.
  ///
  /// In en, this message translates to:
  /// **'The semester hasn\'t started yet.'**
  String get emptyBeforeSemester;

  /// Second line before the semester starts.
  ///
  /// In en, this message translates to:
  /// **'Your timetable appears as soon as it does.'**
  String get emptyBeforeSemesterSub;

  /// Shown for dates after the semester ends.
  ///
  /// In en, this message translates to:
  /// **'The semester is over.'**
  String get emptyAfterSemester;

  /// Second line after the semester ends.
  ///
  /// In en, this message translates to:
  /// **'Nothing more is scheduled.'**
  String get emptyAfterSemesterSub;

  /// An empty day in the Week view.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day.'**
  String get dayNoLessons;

  /// Title of the demo-only time travel sheet.
  ///
  /// In en, this message translates to:
  /// **'Time travel'**
  String get timeTravelTitle;

  /// Explains what the time travel sheet does.
  ///
  /// In en, this message translates to:
  /// **'Demo only. See the app at another moment.'**
  String get timeTravelSubtitle;

  /// Resets the demo clock to real time.
  ///
  /// In en, this message translates to:
  /// **'Back to now'**
  String get timeTravelNow;

  /// Jumps the demo clock before the first class.
  ///
  /// In en, this message translates to:
  /// **'Early morning'**
  String get timeTravelMorning;

  /// Jumps the demo clock into a running lesson.
  ///
  /// In en, this message translates to:
  /// **'During a class'**
  String get timeTravelDuringClass;

  /// Jumps the demo clock to after the last class.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get timeTravelEvening;

  /// Jumps the demo clock to Saturday.
  ///
  /// In en, this message translates to:
  /// **'Weekend'**
  String get timeTravelWeekend;

  /// Jumps the demo clock into the holiday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get timeTravelHoliday;

  /// Shown while the demo clock is shifted.
  ///
  /// In en, this message translates to:
  /// **'Showing {time}'**
  String timeTravelActive(String time);

  /// Row label on the lesson sheet.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get labelTime;

  /// Row label on the lesson sheet.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get labelRoom;

  /// Row label on the lesson sheet.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get labelBuilding;

  /// Row label on the lesson sheet.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get labelTeacher;

  /// Row label on the lesson sheet.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get labelNotes;

  /// Section header on the lesson sheet when the admin changed something.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get labelChange;

  /// Empty state for the Updates feed.
  ///
  /// In en, this message translates to:
  /// **'Nothing new.'**
  String get updatesEmpty;

  /// Second line of the Updates empty state.
  ///
  /// In en, this message translates to:
  /// **'Changes and announcements appear here.'**
  String get updatesEmptySub;

  /// Relative date on an update from today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get updatesToday;

  /// Relative date on an update from yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get updatesYesterday;

  /// Settings section header.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get settingsCourse;

  /// Settings row label.
  ///
  /// In en, this message translates to:
  /// **'Subgroup'**
  String get settingsSubgroup;

  /// Destructive settings row.
  ///
  /// In en, this message translates to:
  /// **'Leave course'**
  String get settingsLeaveCourse;

  /// Header for the fallback section shown when the course fails to load.
  ///
  /// In en, this message translates to:
  /// **'Your course couldn\'t be loaded.'**
  String get settingsCourseUnavailable;

  /// Confirmation sheet title.
  ///
  /// In en, this message translates to:
  /// **'Leave this course?'**
  String get settingsLeaveConfirmTitle;

  /// Confirmation sheet body.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need the course code to join again.'**
  String get settingsLeaveConfirmBody;

  /// Settings section header.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// Settings row label.
  ///
  /// In en, this message translates to:
  /// **'Daily summary'**
  String get settingsDailySummary;

  /// Settings row label for the summary time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get settingsSummaryTime;

  /// Settings row label.
  ///
  /// In en, this message translates to:
  /// **'Before class'**
  String get settingsBeforeClass;

  /// A reminder lead time.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String settingsMinutesBefore(int minutes);

  /// Settings row label.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get settingsTestNotification;

  /// Confirms the test notification was actually posted.
  ///
  /// In en, this message translates to:
  /// **'Sent. Check your notifications.'**
  String get settingsTestSent;

  /// Shown when the OS permission is refused, so the test cannot appear.
  ///
  /// In en, this message translates to:
  /// **'Android is blocking notifications for Unify. Turn them on in Settings → Apps → Unify → Notifications.'**
  String get settingsTestBlocked;

  /// Shown when the notification service could not start at all.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send it. Reopen Unify and try again.'**
  String get settingsTestFailed;

  /// Settings row that opens battery help.
  ///
  /// In en, this message translates to:
  /// **'Notifications not arriving?'**
  String get settingsBatteryHelp;

  /// Explains how reminders stay correct.
  ///
  /// In en, this message translates to:
  /// **'Reminders are planned from the latest timetable every time the app syncs, so they never mention a cancelled class.'**
  String get settingsNotificationsFooter;

  /// Settings section header.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// Settings row label.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// Demo-only settings row.
  ///
  /// In en, this message translates to:
  /// **'Design gallery'**
  String get settingsDesignGallery;

  /// Dismisses a confirmation.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// Expands a long announcement in the Updates feed.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get actionMore;

  /// Collapses an expanded announcement.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get actionLess;

  /// Confirms leaving a course.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get actionLeave;

  /// Settings row label for how long before a class the reminder arrives.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get settingsRemindMe;

  /// Quiet line shown when there is no connection and the cached timetable is fresh.
  ///
  /// In en, this message translates to:
  /// **'Offline · updated just now'**
  String get offlineJustNow;

  /// Quiet line shown when there is no connection.
  ///
  /// In en, this message translates to:
  /// **'Offline · updated {minutes} min ago'**
  String offlineMinutes(int minutes);

  /// Quiet line shown when there is no connection.
  ///
  /// In en, this message translates to:
  /// **'Offline · updated {hours} h ago'**
  String offlineHours(int hours);

  /// Quiet line shown when there is no connection.
  ///
  /// In en, this message translates to:
  /// **'Offline · updated {days} d ago'**
  String offlineDays(int days);

  /// Shown when there is no connection and nothing has ever synced.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineUnknown;

  /// Admin bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get adminTabDashboard;

  /// Admin bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Timetable'**
  String get adminTabTimetable;

  /// Admin bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get adminTabCourses;

  /// Admin bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get adminTabMore;

  /// Leaves the admin panel and returns to the student app.
  ///
  /// In en, this message translates to:
  /// **'Exit admin mode'**
  String get adminExit;

  /// Dashboard statistic label.
  ///
  /// In en, this message translates to:
  /// **'Last published'**
  String get adminLastPublished;

  /// Dashboard value when no timetable has been published.
  ///
  /// In en, this message translates to:
  /// **'Nothing published yet'**
  String get adminNeverPublished;

  /// Dashboard statistic.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 course} other{{count} courses}}'**
  String adminCourseCount(int count);

  /// Dashboard statistic.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 student in the last 30 days} other{{count} students in the last 30 days}}'**
  String adminActiveStudents(int count);

  /// Dashboard section header.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get adminQuickActions;

  /// Quick action.
  ///
  /// In en, this message translates to:
  /// **'Import timetable'**
  String get adminImportTimetable;

  /// Quick action.
  ///
  /// In en, this message translates to:
  /// **'One-day change'**
  String get adminOneDayChange;

  /// Quick action.
  ///
  /// In en, this message translates to:
  /// **'New announcement'**
  String get adminNewAnnouncement;

  /// The admin list of everything already sent.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get adminAnnouncements;

  /// Title of the sheet when changing one that is already out.
  ///
  /// In en, this message translates to:
  /// **'Edit announcement'**
  String get adminEditAnnouncement;

  /// Confirms an edit reached every student.
  ///
  /// In en, this message translates to:
  /// **'Announcement updated'**
  String get adminAnnouncementSaved;

  /// Confirms it has been removed from every feed.
  ///
  /// In en, this message translates to:
  /// **'Announcement withdrawn'**
  String get adminAnnouncementDeleted;

  /// Destructive action inside the edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Withdraw announcement'**
  String get adminDeleteAnnouncement;

  /// Explains what withdrawing does before it is confirmed.
  ///
  /// In en, this message translates to:
  /// **'It disappears from every student’s Updates. This cannot be undone.'**
  String get adminDeleteAnnouncementBody;

  /// Empty state for the announcements list.
  ///
  /// In en, this message translates to:
  /// **'Nothing sent yet.'**
  String get adminNoAnnouncements;

  /// Audience label on a row in the announcements list.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get adminAnnouncementEveryone;

  /// Audience label when an announcement went to selected courses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 course} other{{count} courses}}'**
  String adminAnnouncementCourses(int count);

  /// Quick action.
  ///
  /// In en, this message translates to:
  /// **'Preview as student'**
  String get adminPreviewAsStudent;

  /// Floating label while an admin is inside a student preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get adminPreviewEyebrow;

  /// Leaves the student preview and returns to the admin panel.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get adminPreviewExit;

  /// Dashboard section header.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get adminRecentActivity;

  /// Button that creates a course.
  ///
  /// In en, this message translates to:
  /// **'New course'**
  String get adminNewCourse;

  /// Field label. The name the import file refers to the course by.
  ///
  /// In en, this message translates to:
  /// **'Short name'**
  String get adminCourseShortName;

  /// Example short name.
  ///
  /// In en, this message translates to:
  /// **'CS-2A'**
  String get adminCourseShortNameHint;

  /// Field label. What students see.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get adminCourseTitle;

  /// Example full course name.
  ///
  /// In en, this message translates to:
  /// **'Computer Science · Year 2 · Group A'**
  String get adminCourseTitleHint;

  /// Toggle label.
  ///
  /// In en, this message translates to:
  /// **'Splits into subgroups'**
  String get adminCourseHasSubgroups;

  /// Toggle label on the new course sheet.
  ///
  /// In en, this message translates to:
  /// **'Choose the code myself'**
  String get adminCourseCustomCode;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Join code'**
  String get adminCourseCode;

  /// Action on a course.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get adminCopyCode;

  /// Action on a course.
  ///
  /// In en, this message translates to:
  /// **'Share code'**
  String get adminShareCode;

  /// Action that replaces a course's join code.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get adminRegenerateCode;

  /// Explains what regenerating a code does.
  ///
  /// In en, this message translates to:
  /// **'The old code stops working straight away. Students who already joined stay joined.'**
  String get adminRegenerateWarning;

  /// Action on a course.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get adminArchiveCourse;

  /// Action on an archived course.
  ///
  /// In en, this message translates to:
  /// **'Bring back'**
  String get adminUnarchiveCourse;

  /// Chip on an archived course.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get adminArchived;

  /// How many devices joined a course.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No students yet} =1{1 student} other{{count} students}}'**
  String adminStudentCount(int count);

  /// Toast after copying a join code.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get adminCodeCopied;

  /// Empty state on the Courses tab.
  ///
  /// In en, this message translates to:
  /// **'No courses yet.'**
  String get adminNoCourses;

  /// Second line of the Courses empty state.
  ///
  /// In en, this message translates to:
  /// **'Create one, then share its code with the group.'**
  String get adminNoCoursesSub;

  /// Prompt on the Timetable tab before a course is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose a course'**
  String get adminPickCourse;

  /// Action in the timetable editor.
  ///
  /// In en, this message translates to:
  /// **'Add lesson'**
  String get adminAddLesson;

  /// Sheet title.
  ///
  /// In en, this message translates to:
  /// **'Edit lesson'**
  String get adminEditLesson;

  /// Destructive action.
  ///
  /// In en, this message translates to:
  /// **'Delete lesson'**
  String get adminDeleteLesson;

  /// Long-press action on a lesson.
  ///
  /// In en, this message translates to:
  /// **'Duplicate to another day'**
  String get adminDuplicateLesson;

  /// Asked when editing a lesson opened from a date.
  ///
  /// In en, this message translates to:
  /// **'What should this change?'**
  String get adminScopeQuestion;

  /// Option: the change applies to one date.
  ///
  /// In en, this message translates to:
  /// **'Only {date}'**
  String adminScopeOnlyDate(String date);

  /// Option: the change edits the weekly timetable.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get adminScopeEveryWeek;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get adminFieldSubject;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get adminFieldType;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get adminFieldRoom;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get adminFieldBuilding;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get adminFieldTeacher;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get adminFieldNotes;

  /// Lesson field label for odd/even.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get adminFieldWeek;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Subgroup'**
  String get adminFieldSubgroup;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get adminFieldDay;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get adminFieldStart;

  /// Lesson field label.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get adminFieldEnd;

  /// A bell schedule period.
  ///
  /// In en, this message translates to:
  /// **'Period {number}'**
  String adminBellPeriod(int number);

  /// Option in the period picker.
  ///
  /// In en, this message translates to:
  /// **'Custom time'**
  String get adminCustomTime;

  /// Week parity option.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get adminWeekAll;

  /// Week parity option.
  ///
  /// In en, this message translates to:
  /// **'Odd weeks'**
  String get adminWeekOdd;

  /// Week parity option.
  ///
  /// In en, this message translates to:
  /// **'Even weeks'**
  String get adminWeekEven;

  /// Screen title.
  ///
  /// In en, this message translates to:
  /// **'One-day change'**
  String get adminChangeTitle;

  /// Kind of one-day change.
  ///
  /// In en, this message translates to:
  /// **'Cancel the class'**
  String get adminChangeCancel;

  /// Kind of one-day change.
  ///
  /// In en, this message translates to:
  /// **'Change the room'**
  String get adminChangeRoom;

  /// Kind of one-day change.
  ///
  /// In en, this message translates to:
  /// **'Change the time'**
  String get adminChangeTime;

  /// Kind of one-day change.
  ///
  /// In en, this message translates to:
  /// **'Change the teacher'**
  String get adminChangeTeacher;

  /// Kind of one-day change.
  ///
  /// In en, this message translates to:
  /// **'Add an extra class'**
  String get adminChangeExtra;

  /// Optional note field label.
  ///
  /// In en, this message translates to:
  /// **'Note for students'**
  String get adminChangeNote;

  /// Placeholder for the note field.
  ///
  /// In en, this message translates to:
  /// **'Say why, in one line.'**
  String get adminChangeNoteHint;

  /// Primary button on the one-day change screen.
  ///
  /// In en, this message translates to:
  /// **'Publish & notify'**
  String get adminPublishAndNotify;

  /// Toast after a one-day change goes live.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get adminChangePublished;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get adminPickDate;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get adminPickLesson;

  /// Shown when the chosen date has nothing to change.
  ///
  /// In en, this message translates to:
  /// **'No lessons that day.'**
  String get adminNoLessonsThatDay;

  /// Screen title.
  ///
  /// In en, this message translates to:
  /// **'Import timetable'**
  String get adminImportTitle;

  /// Button that opens the file picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get adminImportChooseFile;

  /// Button that fetches the linked sheet.
  ///
  /// In en, this message translates to:
  /// **'Sync from Google Sheets'**
  String get adminImportFromSheets;

  /// Shares the .xlsx template.
  ///
  /// In en, this message translates to:
  /// **'Get the template'**
  String get adminImportGetTemplate;

  /// Warns about Google Sheets publishing lag.
  ///
  /// In en, this message translates to:
  /// **'Google can take a few minutes to refresh a published sheet after you edit it.'**
  String get adminImportSheetsNote;

  /// Field label for the published CSV link.
  ///
  /// In en, this message translates to:
  /// **'Google Sheets link'**
  String get adminImportSheetsLink;

  /// Placeholder for the sheets link field.
  ///
  /// In en, this message translates to:
  /// **'Paste the Publish to web → CSV link'**
  String get adminImportSheetsLinkHint;

  /// Header over the blocking errors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 problem to fix} other{{count} problems to fix}}'**
  String adminImportErrors(int count);

  /// Header over the non-blocking warnings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing to check} other{{count} things to check}}'**
  String adminImportWarnings(int count);

  /// Shown when the file matches what is already published.
  ///
  /// In en, this message translates to:
  /// **'Nothing would change.'**
  String get adminImportNoChanges;

  /// Turns unknown courses into new ones.
  ///
  /// In en, this message translates to:
  /// **'Create these courses'**
  String get adminImportCreateCourses;

  /// Lists course short names the file mentions that do not exist.
  ///
  /// In en, this message translates to:
  /// **'{names} are not courses yet.'**
  String adminImportUnknownCourses(String names);

  /// Preview summary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 added} other{{count} added}}'**
  String adminPreviewAdded(int count);

  /// Preview summary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 changed} other{{count} changed}}'**
  String adminPreviewChanged(int count);

  /// Preview summary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 removed} other{{count} removed}}'**
  String adminPreviewRemoved(int count);

  /// Preview summary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unchanged} other{{count} unchanged}}'**
  String adminPreviewUnchanged(int count);

  /// Warns that cancellations pointing at removed lessons go too.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 one-day change will be removed with it} other{{count} one-day changes will be removed with them}}'**
  String adminPreviewOrphans(int count);

  /// Toggle on the publish step.
  ///
  /// In en, this message translates to:
  /// **'Notify students'**
  String get adminNotifyStudents;

  /// Primary button that commits an import.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get adminPublish;

  /// Toast after publishing.
  ///
  /// In en, this message translates to:
  /// **'Timetable published'**
  String get adminPublished;

  /// Screen title.
  ///
  /// In en, this message translates to:
  /// **'New announcement'**
  String get adminAnnouncementTitle;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get adminAnnouncementHeading;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get adminAnnouncementBody;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Who sees it'**
  String get adminAnnouncementAudience;

  /// Announcement audience option.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get adminAudienceEveryone;

  /// Announcement audience option.
  ///
  /// In en, this message translates to:
  /// **'Selected courses'**
  String get adminAudienceSelected;

  /// Toast after sending.
  ///
  /// In en, this message translates to:
  /// **'Announcement sent'**
  String get adminAnnouncementSent;

  /// Primary button on the announcement screen.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get adminSend;

  /// Settings row and screen title.
  ///
  /// In en, this message translates to:
  /// **'Semester'**
  String get adminSemester;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get adminSemesterName;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get adminSemesterStart;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get adminSemesterEnd;

  /// Field label for which parity week one has.
  ///
  /// In en, this message translates to:
  /// **'Week 1 is'**
  String get adminWeek1Parity;

  /// Settings row and screen title.
  ///
  /// In en, this message translates to:
  /// **'Holidays'**
  String get adminHolidays;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add holiday'**
  String get adminAddHoliday;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get adminHolidayName;

  /// Settings row and screen title.
  ///
  /// In en, this message translates to:
  /// **'Bell schedule'**
  String get adminBellSchedule;

  /// Settings row and screen title.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get adminHistory;

  /// Action on a past version.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get adminRestore;

  /// Confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Republish this timetable?'**
  String get adminRestoreConfirm;

  /// Confirmation body.
  ///
  /// In en, this message translates to:
  /// **'It goes through the same check and preview as any other publish.'**
  String get adminRestoreConfirmBody;

  /// Toast after restoring a version.
  ///
  /// In en, this message translates to:
  /// **'Timetable restored'**
  String get adminRestored;

  /// Empty state on the history screen.
  ///
  /// In en, this message translates to:
  /// **'Nothing published yet.'**
  String get adminNoHistory;

  /// Settings row.
  ///
  /// In en, this message translates to:
  /// **'Change admin code'**
  String get adminChangeAdminCode;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'New admin code'**
  String get adminNewAdminCode;

  /// Explains the admin code rules.
  ///
  /// In en, this message translates to:
  /// **'At least 12 characters. Every other admin device is signed out.'**
  String get adminAdminCodeRule;

  /// Toast after changing the admin code.
  ///
  /// In en, this message translates to:
  /// **'Admin code changed'**
  String get adminAdminCodeChanged;

  /// Settings row.
  ///
  /// In en, this message translates to:
  /// **'Google Sheets'**
  String get adminGoogleSheets;

  /// Saves a form.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// Destructive action.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// Adds something.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// Puts the spreadsheet row number in front of an import message.
  ///
  /// In en, this message translates to:
  /// **'Row {row}: {message}'**
  String importRowPrefix(int row, String message);

  /// No header row could be found.
  ///
  /// In en, this message translates to:
  /// **'this file has no heading row. The first row should name the columns — course, day, start, end, subject.'**
  String get importMissingHeader;

  /// A required column is absent.
  ///
  /// In en, this message translates to:
  /// **'the file has no “{column}” column.'**
  String importMissingColumn(String column);

  /// The header was found but there are no data rows.
  ///
  /// In en, this message translates to:
  /// **'the file has headings but no lessons under them.'**
  String get importNoRows;

  /// A required value is blank.
  ///
  /// In en, this message translates to:
  /// **'“{column}” is empty, and it is required.'**
  String importMissingValue(String column);

  /// The day column could not be read.
  ///
  /// In en, this message translates to:
  /// **'“{value}” is not a day. Use Monday to Sunday, Mon to Sun, or 1 to 7.'**
  String importUnknownDay(String value);

  /// A time could not be read.
  ///
  /// In en, this message translates to:
  /// **'“{value}” is not a time. Write it as 08:00.'**
  String importBadTime(String value, String column);

  /// The end time is not after the start time.
  ///
  /// In en, this message translates to:
  /// **'end time {end} is before start time {start}.'**
  String importEndBeforeStart(String end, String start);

  /// The week column is invalid.
  ///
  /// In en, this message translates to:
  /// **'“{value}” is not a week. Use all, odd or even.'**
  String importInvalidWeek(String value);

  /// The subgroup column is invalid.
  ///
  /// In en, this message translates to:
  /// **'“{value}” is not a subgroup. Use all, 1 or 2.'**
  String importInvalidSubgroup(String value);

  /// The course short name matches nothing.
  ///
  /// In en, this message translates to:
  /// **'there is no course called “{value}”.'**
  String importUnknownCourse(String value);

  /// Two lessons sit on top of each other.
  ///
  /// In en, this message translates to:
  /// **'{subject} overlaps {other}, on row {otherRow}.'**
  String importOverlap(String subject, String other, int otherRow);

  /// A suspiciously long lesson.
  ///
  /// In en, this message translates to:
  /// **'{subject} runs for more than four hours. Check the end time.'**
  String importTooLong(String subject);

  /// An exact repeat.
  ///
  /// In en, this message translates to:
  /// **'this is the same lesson as row {otherRow}.'**
  String importDuplicate(int otherRow);

  /// Times that match no bell period.
  ///
  /// In en, this message translates to:
  /// **'{start}–{end} does not match any period in the bell schedule.'**
  String importOffBellSchedule(String start, String end);

  /// Title of the day picker when duplicating a lesson.
  ///
  /// In en, this message translates to:
  /// **'Copy to these days'**
  String get adminDuplicateTo;

  /// Toast after duplicating a lesson.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copied to 1 day} other{Copied to {count} days}}'**
  String adminDuplicated(int count);

  /// Button that makes the bell schedule editable.
  ///
  /// In en, this message translates to:
  /// **'Edit periods'**
  String get adminEditBellSchedule;

  /// Button on the bell schedule editor.
  ///
  /// In en, this message translates to:
  /// **'Add a period'**
  String get adminAddPeriod;

  /// Toast after saving the bell schedule.
  ///
  /// In en, this message translates to:
  /// **'Bell schedule saved'**
  String get adminBellSaved;

  /// Android notification channel name.
  ///
  /// In en, this message translates to:
  /// **'Daily summary'**
  String get channelSummary;

  /// Android notification channel description.
  ///
  /// In en, this message translates to:
  /// **'An evening summary of tomorrow\'s classes.'**
  String get channelSummaryDescription;

  /// Android notification channel name.
  ///
  /// In en, this message translates to:
  /// **'Class reminders'**
  String get channelReminders;

  /// Android notification channel description.
  ///
  /// In en, this message translates to:
  /// **'A reminder shortly before each class.'**
  String get channelRemindersDescription;

  /// Android notification channel name.
  ///
  /// In en, this message translates to:
  /// **'Changes & announcements'**
  String get channelChanges;

  /// Android notification channel description.
  ///
  /// In en, this message translates to:
  /// **'Timetable changes and messages from your admin.'**
  String get channelChangesDescription;

  /// Title of the evening summary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Tomorrow: 1 class} other{Tomorrow: {count} classes}}'**
  String notifySummaryTitle(int count);

  /// Body of the evening summary. The room part is already formatted, including its separator, or empty.
  ///
  /// In en, this message translates to:
  /// **'First at {time} · {subject}{room}'**
  String notifySummaryBody(String time, String subject, String room);

  /// Title of a before-class reminder.
  ///
  /// In en, this message translates to:
  /// **'{subject} in {minutes} min'**
  String notifyBeforeClassTitle(String subject, int minutes);

  /// Appended to a notification body when the room is known.
  ///
  /// In en, this message translates to:
  /// **', {room}'**
  String notifyRoomSuffix(String room);

  /// Title of the test notification.
  ///
  /// In en, this message translates to:
  /// **'Notifications are working'**
  String get notifyTestTitle;

  /// Body of the test notification.
  ///
  /// In en, this message translates to:
  /// **'This is what a reminder looks like.'**
  String get notifyTestBody;

  /// Screen title.
  ///
  /// In en, this message translates to:
  /// **'Notifications not arriving?'**
  String get batteryHelpTitle;

  /// Explains why reminders may not arrive.
  ///
  /// In en, this message translates to:
  /// **'Some phones stop apps running in the background to save power, which also stops reminders. Find your phone below and allow Unify to run.'**
  String get batteryHelpIntro;

  /// Section for the standard Android setting.
  ///
  /// In en, this message translates to:
  /// **'Most phones'**
  String get batteryHelpGeneric;

  /// Steps for stock Android.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → Unify → Battery → Unrestricted.'**
  String get batteryHelpGenericSteps;

  /// Battery help section.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi, Redmi and POCO'**
  String get batteryHelpXiaomi;

  /// Battery help steps.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → Manage apps → Unify. Turn on Autostart, and set Battery saver to No restrictions.'**
  String get batteryHelpXiaomiSteps;

  /// Battery help section.
  ///
  /// In en, this message translates to:
  /// **'Samsung'**
  String get batteryHelpSamsung;

  /// Battery help steps.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → Background usage limits. Make sure Unify is not in Sleeping apps or Deep sleeping apps.'**
  String get batteryHelpSamsungSteps;

  /// Battery help section.
  ///
  /// In en, this message translates to:
  /// **'Huawei and Honor'**
  String get batteryHelpHuawei;

  /// Battery help steps.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → App launch. Switch Unify to Manage manually and turn on all three options.'**
  String get batteryHelpHuaweiSteps;

  /// Battery help section.
  ///
  /// In en, this message translates to:
  /// **'Oppo, Realme and OnePlus'**
  String get batteryHelpOppo;

  /// Battery help steps.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → App battery usage → Unify. Turn on Allow background activity and Allow auto launch.'**
  String get batteryHelpOppoSteps;

  /// Battery help section.
  ///
  /// In en, this message translates to:
  /// **'Vivo and iQOO'**
  String get batteryHelpVivo;

  /// Battery help steps.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → High background power consumption. Allow Unify, then turn on Autostart for it.'**
  String get batteryHelpVivoSteps;

  /// Button that opens the phone's own settings page.
  ///
  /// In en, this message translates to:
  /// **'Open battery settings'**
  String get batteryHelpOpenSettings;

  /// Button that opens Android's exact alarm permission screen.
  ///
  /// In en, this message translates to:
  /// **'Allow exact timing'**
  String get batteryHelpExactAlarms;

  /// Explains the exact alarm permission.
  ///
  /// In en, this message translates to:
  /// **'Without this, Android may deliver reminders a few minutes late.'**
  String get batteryHelpExactAlarmsNote;

  /// Shown on the home screen widget when there are no classes today or tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Nothing coming up'**
  String get widgetNothingComing;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LEn();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
