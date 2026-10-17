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
  /// **'Teacher'**
  String get labelTeacher;

  /// Section header on the lesson sheet when the admin changed something.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get labelChange;

  /// Settings section header.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get settingsCourse;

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

  /// Saves a form.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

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

  /// Lesson type.
  ///
  /// In en, this message translates to:
  /// **'Exam'**
  String get typeExam;

  /// Heading on the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// Explains which account to use.
  ///
  /// In en, this message translates to:
  /// **'Use the same username and password as the student portal.'**
  String get signInSubtitle;

  /// Label for the portal username field.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get signInUsername;

  /// Label for the portal password field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInPassword;

  /// Primary button on the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// Shown when the portal rejects the credentials.
  ///
  /// In en, this message translates to:
  /// **'That username and password didn\'t work.'**
  String get signInWrongDetails;

  /// Shown when signing in while offline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again when you\'re back online.'**
  String get signInOffline;

  /// Shown when the portal refuses the app itself, which is not the student’s fault.
  ///
  /// In en, this message translates to:
  /// **'Unify can\'t reach the portal right now.'**
  String get signInBlocked;

  /// Accessibility label for the reveal button in the password field.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get signInShowPassword;

  /// Accessibility label for the reveal button once the password is visible.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get signInHidePassword;

  /// Settings section title.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// Row label above the portal username.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get settingsSignedInAs;

  /// Row label for the student group the portal reports.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get settingsGroup;

  /// Destructive row in Settings.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// Title of the sign-out confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutTitle;

  /// Body of the sign-out confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'Your timetable and marks are removed from this phone. Signing in again brings them back.'**
  String get settingsSignOutBody;

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get tabCourses;

  /// Chip on a lesson that was not on the timetable at the last sync.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get lessonAdded;

  /// Chip on a lesson several groups attend together.
  ///
  /// In en, this message translates to:
  /// **'With other groups'**
  String get lessonSharedGroups;

  /// Attendance state.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get statusPresent;

  /// Attendance state.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get statusAbsent;

  /// Attendance state.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get statusLate;

  /// Attendance state.
  ///
  /// In en, this message translates to:
  /// **'Excused'**
  String get statusExcused;

  /// Attendance state.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get statusNotMarked;

  /// Section heading on the lesson sheet, above what the register says.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get lessonRegister;

  /// Large title on the Courses screen.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursesTitle;

  /// Empty state on the Courses screen.
  ///
  /// In en, this message translates to:
  /// **'No subjects yet'**
  String get coursesEmptyTitle;

  /// Empty state body on the Courses screen.
  ///
  /// In en, this message translates to:
  /// **'When the portal publishes your semester, your subjects appear here.'**
  String get coursesEmptyBody;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendanceHeading;

  /// The share of marked classes a student was at.
  ///
  /// In en, this message translates to:
  /// **'{percent}% attended'**
  String attendanceAttended(int percent);

  /// How many of the marked classes were attended.
  ///
  /// In en, this message translates to:
  /// **'{attended} of {expected} classes'**
  String attendanceOf(int attended, int expected);

  /// How many classes of a subject were missed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 missed} other{{count} missed}}'**
  String attendanceMissed(int count);

  /// How many of a subject’s classes have no register entry yet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 not marked yet} other{{count} not marked yet}}'**
  String attendanceUnmarked(int count);

  /// Shown for a subject whose register is empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing marked yet'**
  String get attendanceNothingYet;

  /// Shown when a percentage is built on only a few marked classes.
  ///
  /// In en, this message translates to:
  /// **'Too early to mean much'**
  String get attendanceTooEarly;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get marksHeading;

  /// Heading of the card listing what the last sync changed.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get changesTitle;

  /// Subtitle of the what-changed card.
  ///
  /// In en, this message translates to:
  /// **'{count} changes to your timetable'**
  String changesMany(int count);

  /// What happened to a lesson that disappeared.
  ///
  /// In en, this message translates to:
  /// **'No longer on the timetable'**
  String get changeRemoved;

  /// What happened to a lesson.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get changeMoved;

  /// What happened to a lesson that appeared.
  ///
  /// In en, this message translates to:
  /// **'Added to your timetable'**
  String get changeAdded;

  /// Row label for the faculty or speciality the portal reports.
  ///
  /// In en, this message translates to:
  /// **'Programme'**
  String get settingsProgramme;

  /// Row label for the student number the portal reports.
  ///
  /// In en, this message translates to:
  /// **'Student number'**
  String get settingsStudentNumber;

  /// Chip on Today saying which week of the semester it is.
  ///
  /// In en, this message translates to:
  /// **'Week {number}'**
  String weekNumberPill(int number);

  /// How many exams fall in an exam session.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 exam} other{{count} exams}}'**
  String examCount(int count);

  /// What kind of week it is.
  ///
  /// In en, this message translates to:
  /// **'Teaching'**
  String get periodKindTeaching;

  /// Time travel destination in demo mode.
  ///
  /// In en, this message translates to:
  /// **'Exam week'**
  String get timeTravelExams;

  /// Shown where marks would be, because the portal does not publish them.
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get marksUnavailable;

  /// Explains why the Marks section is empty.
  ///
  /// In en, this message translates to:
  /// **'The portal does not publish marks to the app yet. When it does, they appear here.'**
  String get marksUnavailableBody;

  /// Heading of the card summing attendance across every subject.
  ///
  /// In en, this message translates to:
  /// **'This semester'**
  String get attendanceOverall;

  /// Subtitle of the overall attendance card.
  ///
  /// In en, this message translates to:
  /// **'{subjects} subjects · {marked} classes marked'**
  String attendanceAcross(int subjects, int marked);

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// Large title on the Profile screen.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// Profile section listing the subjects a student is taking.
  ///
  /// In en, this message translates to:
  /// **'Enrolled courses'**
  String get profileCourses;

  /// Shown in place of the course list before the portal publishes a semester.
  ///
  /// In en, this message translates to:
  /// **'No subjects yet'**
  String get profileNoCourses;

  /// The raw register counts for one subject, as the portal sends them.
  ///
  /// In en, this message translates to:
  /// **'{present} present · {absent} absent · {late} late · {excused} excused'**
  String attendanceCounts(int present, int absent, int late, int excused);

  /// How much of a subject the register has not reached.
  ///
  /// In en, this message translates to:
  /// **'{unmarked} of {total} not marked yet'**
  String attendanceUnmarkedOf(int unmarked, int total);

  /// The portal’s own percentage, which divides by every lesson of the semester.
  ///
  /// In en, this message translates to:
  /// **'Portal: {percent}% of all {total}'**
  String attendancePortalPercent(int percent, int total);

  /// Which year of their programme a student is in.
  ///
  /// In en, this message translates to:
  /// **'Year {year}'**
  String profileYear(String year);

  /// Label above the one attendance figure on Profile.
  ///
  /// In en, this message translates to:
  /// **'Overall attendance'**
  String get attendanceOverall2;

  /// Warning banner on Profile, below 75%.
  ///
  /// In en, this message translates to:
  /// **'Your attendance is getting low'**
  String get attendanceLowTitle;

  /// Warning banner on Profile, below 60%.
  ///
  /// In en, this message translates to:
  /// **'Attendance critically low'**
  String get attendanceCriticalTitle;

  /// Body of the critical attendance banner.
  ///
  /// In en, this message translates to:
  /// **'You risk being barred from exams. Talk to your dean’s office.'**
  String get attendanceCriticalBody;

  /// The counts the overall percentage is worked out from.
  ///
  /// In en, this message translates to:
  /// **'{attended} of {expected} classes attended'**
  String attendanceOfExpected(int attended, int expected);

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get tabUpdates2;

  /// Large title on the Updates screen.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updatesTitle;

  /// Empty state when the university has published nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing new'**
  String get updatesEmptyTitle;

  /// Empty state body on the Updates screen.
  ///
  /// In en, this message translates to:
  /// **'Announcements from the university appear here.'**
  String get updatesEmptyBody;

  /// Shown when the portal has no announcements endpoint.
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get updatesUnavailableTitle;

  /// Explains why the Updates screen is empty.
  ///
  /// In en, this message translates to:
  /// **'The portal does not publish announcements to the app yet. When it does, they appear here.'**
  String get updatesUnavailableBody;

  /// Shown when the phone has nothing to open a URL with.
  ///
  /// In en, this message translates to:
  /// **'That link wouldn\'t open.'**
  String get updatesLinkFailed;

  /// Badge under the student’s name when the portal says their enrolment is active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get profileActive;

  /// The student’s speciality, code and name together.
  ///
  /// In en, this message translates to:
  /// **'Speciality: {value}'**
  String profileSpeciality(String value);

  /// Which year of their speciality the student is in.
  ///
  /// In en, this message translates to:
  /// **'Course: {value}'**
  String profileCourse(String value);

  /// Row label on the attendance card, when the portal reports hours.
  ///
  /// In en, this message translates to:
  /// **'Absence hours this semester'**
  String get absenceHoursTitle;

  /// Row label on the attendance card, counting lessons rather than hours.
  ///
  /// In en, this message translates to:
  /// **'Classes missed this semester'**
  String get absenceLessonsTitle;

  /// Absences used against the limit. The used figure may exceed it.
  ///
  /// In en, this message translates to:
  /// **'{used} / {limit}'**
  String absenceOutOf(String used, int limit);

  /// Classes missed out of the classes marked so far.
  ///
  /// In en, this message translates to:
  /// **'{missed} of {expected}'**
  String absenceOfExpected(int missed, int expected);

  /// Shown on the attendance card at 75% of the limit.
  ///
  /// In en, this message translates to:
  /// **'Warning: you are approaching the critical threshold of {limit} absence hours.'**
  String absenceApproaching(int limit);

  /// Shown on the attendance card at 90% of the limit.
  ///
  /// In en, this message translates to:
  /// **'You are at {used} of {limit} absence hours. Past the limit you can be barred from exams.'**
  String absenceAtLimit(int used, int limit);

  /// Card heading on Profile.
  ///
  /// In en, this message translates to:
  /// **'GPA'**
  String get gpaTitle;

  /// Card heading on Profile.
  ///
  /// In en, this message translates to:
  /// **'Grades'**
  String get gradesCardTitle;

  /// Explains the empty Grades and GPA card.
  ///
  /// In en, this message translates to:
  /// **'The portal does not publish grades or GPA to the app yet. When it does, they appear here.'**
  String get gradesGpaUnavailable;

  /// Label under a GPA figure.
  ///
  /// In en, this message translates to:
  /// **'Current semester'**
  String get gpaCurrent;

  /// Label under a GPA figure.
  ///
  /// In en, this message translates to:
  /// **'Cumulative'**
  String get gpaCumulative;

  /// The scale a GPA is measured on.
  ///
  /// In en, this message translates to:
  /// **'out of {scale}'**
  String gpaOutOf(String scale);

  /// Shown on the Grades card when the portal has marks but none for this student.
  ///
  /// In en, this message translates to:
  /// **'Nothing marked yet'**
  String get gradesNoneYet;

  /// How much of a subject one mark is worth.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of the subject'**
  String gradesWeightShare(int percent);

  /// A mark and what it was out of.
  ///
  /// In en, this message translates to:
  /// **'{score} of {max}'**
  String gradesOutOf(String score, String max);

  /// A piece of work that has been set but not marked.
  ///
  /// In en, this message translates to:
  /// **'Not marked yet'**
  String get gradesAwaited;

  /// Row label on the attendance card: how much has been missed.
  ///
  /// In en, this message translates to:
  /// **'Absences this semester'**
  String get absencesTitle;

  /// Banner shown when absences pass half the limit.
  ///
  /// In en, this message translates to:
  /// **'Watch your attendance'**
  String get absenceWatch;

  /// Banner shown when absences pass three quarters of the limit.
  ///
  /// In en, this message translates to:
  /// **'Critical: you are at risk of being barred from exams.'**
  String get absenceBarred;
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
