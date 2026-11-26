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

  /// Button in the Week header, shown only when the open day is not today. Jumps back to it.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get weekBackToToday;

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

  /// Row in the About section that opens the privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyOpen;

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

  /// Under “done for today”: the day's own register, when nothing was missed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 of 1 marked present} other{{count} of {total} marked present}}'**
  String todayAllPresent(int count, int total);

  /// Under “done for today”, when the register marks an absence. The fact worth leading with.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 of {total} missed} other{{count} of {total} missed}}'**
  String todayMissedCount(int count, int total);

  /// Under “done for today”, when some lessons have a register entry and some do not.
  ///
  /// In en, this message translates to:
  /// **'{marked} of {total} marked so far'**
  String todayPartlyMarked(int marked, int total);

  /// Under “done for today”, when no teacher has filled the register in. Most of a day looks like this.
  ///
  /// In en, this message translates to:
  /// **'Nothing marked yet'**
  String get todayNothingMarked;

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

  /// Row label on the lesson sheet.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get labelTime;

  /// Row label on the lesson sheet, before the day the lesson is on.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get labelDate;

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

  /// Settings section header.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// Row in the About section that opens the phone's mail app with a message to the developer already addressed.
  ///
  /// In en, this message translates to:
  /// **'Contact developer'**
  String get settingsContact;

  /// Body the mail app opens with. A greeting, room to type, and the build it was sent from — so a bug report says which version it is about without anybody having to ask.
  ///
  /// In en, this message translates to:
  /// **'Hi,\n\n\n—\nUnify {version} · {platform}'**
  String contactBody(String version, String platform);

  /// Toast when the phone has no mail account, so there is nothing for a mailto: link to open. The address is copied instead, which is the only useful thing left to do.
  ///
  /// In en, this message translates to:
  /// **'No mail app set up. The address is on your clipboard.'**
  String get contactNoMailApp;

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

  /// Body of a before-class reminder for a recitation. Comes before the room, which is appended with notifyRoomSuffix. No terminal full stop: notification bodies here do not take one.
  ///
  /// In en, this message translates to:
  /// **'A recitation — attendance is not required'**
  String get notifyOptional;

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

  /// Eyebrow over the lessons after the next one, on the larger home screen widgets. Shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Then'**
  String get widgetThen;

  /// Header over today's lessons on the Today's Lessons home screen widget. Shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get widgetToday;

  /// Home screen widget countdown, with one minute of the lesson to go. The widgets count the minutes down themselves, from the device clock, so both forms of this plural are handed over and the native side picks one — which is also why %d is a bare format specifier here rather than an ICU placeholder: gen-l10n must leave this string whole.
  ///
  /// In en, this message translates to:
  /// **'1 min left'**
  String get widgetMinutesLeftOne;

  /// Home screen widget countdown: how much of the running lesson is left. %d is the number of minutes, substituted by the widget itself. See widgetMinutesLeftOne.
  ///
  /// In en, this message translates to:
  /// **'%d min left'**
  String get widgetMinutesLeftMany;

  /// Home screen widget: the lesson's last few seconds, where a count of minutes would read zero.
  ///
  /// In en, this message translates to:
  /// **'Ending now'**
  String get widgetEndingNow;

  /// Home screen widget: when the running lesson ends, under the countdown. %s is a time the app has already formatted, like 11:20.
  ///
  /// In en, this message translates to:
  /// **'until %s'**
  String get widgetUntilTime;

  /// Home screen widget, before anything has started today: the first lesson begins within a minute. See widgetMinutesLeftOne for why this is a pair rather than an ICU plural.
  ///
  /// In en, this message translates to:
  /// **'First lesson in 1 min'**
  String get widgetFirstLessonOne;

  /// Home screen widget, before anything has started today: how long until the first lesson. %d is the number of minutes, substituted by the widget itself.
  ///
  /// In en, this message translates to:
  /// **'First lesson in %d min'**
  String get widgetFirstLessonMany;

  /// Home screen widget, when the first lesson is more than an hour away and a count of minutes has stopped being useful. %s is a start time the app has already formatted, like 08:00.
  ///
  /// In en, this message translates to:
  /// **'First lesson at %s'**
  String get widgetFirstLessonAt;

  /// Home screen widget, between two of today's lessons, with a minute of the break left. See widgetMinutesLeftOne for why this is a pair.
  ///
  /// In en, this message translates to:
  /// **'Break · 1 min'**
  String get widgetBreakOne;

  /// Home screen widget, between two of today's lessons: how much of the break is left. %d is the number of minutes, substituted by the widget itself.
  ///
  /// In en, this message translates to:
  /// **'Break · %d min'**
  String get widgetBreakMany;

  /// Home screen widget: the lesson after the one on screen. %s is the subject, substituted by the widget itself, which then joins a start time on with a middle dot.
  ///
  /// In en, this message translates to:
  /// **'Next: %s'**
  String get widgetNextUp;

  /// Home screen widget: every lesson today has finished.
  ///
  /// In en, this message translates to:
  /// **'Done for today 🎉'**
  String get widgetDoneForToday;

  /// Home screen widget: today has no lessons at all — a weekend, or a holiday.
  ///
  /// In en, this message translates to:
  /// **'No lessons today'**
  String get widgetNoLessonsToday;

  /// Shown on the home screen widget when there is nothing left in the week ahead.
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

  /// Shown under the username field when the portal has no account with that username — it answers 404 for this, separately from a wrong password.
  ///
  /// In en, this message translates to:
  /// **'No account found with this username'**
  String get signInNoSuchUser;

  /// Shown under the password field when the username exists and the password does not match it.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password'**
  String get signInWrongPassword;

  /// Shown under the username field when Sign in is tapped with it empty. Checked on the phone, before any request.
  ///
  /// In en, this message translates to:
  /// **'Enter your username'**
  String get signInEnterUsername;

  /// Shown under the password field when Sign in is tapped with it empty. Checked on the phone, before any request.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get signInEnterPassword;

  /// Shown when the phone could not reach the network at all — DNS never resolved. The student's own connection is the thing to look at.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get signInOffline;

  /// Shown when the phone is online but the portal timed out or refused the connection. Says plainly that nothing the student typed is wrong, because the old wording sent them hunting for a typo.
  ///
  /// In en, this message translates to:
  /// **'The portal isn\'t answering. Your details are fine — try again in a minute.'**
  String get signInPortalSilent;

  /// Shown when the portal refused the app itself — a withdrawn key, or a reply the app could not read. Never the student's fault, and it has to say so: “Couldn’t sign in” reads as a wrong password.
  ///
  /// In en, this message translates to:
  /// **'The portal turned Unify away, not you. Try again in a minute.'**
  String get signInBlocked;

  /// Shown when the app was built with an empty PORTAL_API_KEY. Unreachable in any normal build since the key has a default; it reads like any other failure rather than showing a student a build instruction.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in. Please try again.'**
  String get signInNoKey;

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

  /// Line under the Sign in button. Tapping Sign in is the agreement — there is no checkbox to tick. The two placeholders are the link labels, and each is drawn in the accent colour and underlined; both go to the same page until there are two of them.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our {terms} and {privacy}.'**
  String signInConsent(String terms, String privacy);

  /// The first tappable half of the consent line. Its own string because it has to be found inside the formatted sentence to be made a link, and because a translation moves it.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get signInTermsLink;

  /// The second tappable half of the consent line.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get signInPrivacyLink;

  /// Toast when neither the in-app browser nor the phone's own browser would open the terms and privacy page. Says what to do rather than naming a launch mode.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the page. Check your connection and try again.'**
  String get signInLegalFailed;

  /// Switch on the sign-in screen. On, the app keeps the password so it can get a fresh token when the portal expires the old one.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get signInStaySignedIn;

  /// Destructive row in Settings.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// Title of the sign-out confirmation sheet. Two words: the sheet already has a Sign out button under it, so the question only has to name what the button does.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutTitle;

  /// Under the sign-out question. Says the one thing a student might not expect — that this is not a quick toggle — without listing the credentials they already know.
  ///
  /// In en, this message translates to:
  /// **'You will have to sign in again.'**
  String get settingsSignOutBody;

  /// Chip on a lesson that was not on the timetable at the last sync.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get lessonAdded;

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

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendanceHeading;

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

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get tabUpdates;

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

  /// Caption under the student's ID on Profile — what the university identifies them by, and what every form asks for. The value sits above it.
  ///
  /// In en, this message translates to:
  /// **'Student ID'**
  String get profileStudentId;

  /// Caption under the student’s speciality — its code and name together — on the Profile info row.
  ///
  /// In en, this message translates to:
  /// **'Speciality'**
  String get profileSpeciality;

  /// Caption under which year of their speciality the student is in.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get profileCourse;

  /// Toast shown after tapping an info row on Profile copies its value to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get profileCopied;

  /// Screen-reader label for the student’s photo, and for the full-screen view tapping it opens.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhoto;

  /// Row label on the attendance card, when the portal reports hours.
  ///
  /// In en, this message translates to:
  /// **'Absence hours this semester'**
  String get absenceHoursTitle;

  /// Absences used against the limit. The used figure may exceed it.
  ///
  /// In en, this message translates to:
  /// **'{used} / {limit}'**
  String absenceOutOf(String used, int limit);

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

  /// Title of the screen listing every lesson a student was marked absent from.
  ///
  /// In en, this message translates to:
  /// **'Absences'**
  String get absencesScreenTitle;

  /// How many lessons were missed in one subject, on the breakdown at the top of the Absences screen. The line under it says what that is out of, so this one does not repeat the word.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 missed} other{{count} missed}}'**
  String absencesSubjectCount(int count);

  /// Shown on the Absences screen when the register has no absences against this student.
  ///
  /// In en, this message translates to:
  /// **'Nothing missed.'**
  String get absencesNone;

  /// Second line under absencesNone.
  ///
  /// In en, this message translates to:
  /// **'Every lesson a teacher has marked, you were at.'**
  String get absencesNoneSub;

  /// Footnote on the Absences screen when the portal's own total is higher than the number of dated lessons the app can list.
  ///
  /// In en, this message translates to:
  /// **'The portal counts {total} this semester. {dated} of them are on lessons it has dated; the rest are not in the timetable it sends.'**
  String absencesUndated(int total, int dated);

  /// Accessibility label for the back button at the top of a pushed screen.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// The tappable row at the foot of the attendance card, which opens the Absences screen.
  ///
  /// In en, this message translates to:
  /// **'Which lessons'**
  String get absencesOpen;

  /// Banner shown when absences pass half the limit.
  ///
  /// In en, this message translates to:
  /// **'Watch your attendance'**
  String get absenceWatch;

  /// Shown on the attendance card while absences are under half the allowance. The card says where a student stands in every zone, not only the bad ones.
  ///
  /// In en, this message translates to:
  /// **'Good attendance — keep it up.'**
  String get absenceGood;

  /// Shown when the register counts more absences than the allowance permits. Past it is not a risk any more, so it does not get the sentence about risk.
  ///
  /// In en, this message translates to:
  /// **'You are over the limit.'**
  String get absenceExceeded;

  /// Banner shown when absences pass three quarters of the limit.
  ///
  /// In en, this message translates to:
  /// **'Critical: you are at risk of being barred from exams.'**
  String get absenceBarred;

  /// The tappable row on the attendance card that opens the skip calculator.
  ///
  /// In en, this message translates to:
  /// **'How many can I miss'**
  String get skipOpen;

  /// Title of the skip calculator screen. A noun, like every other title in the app, and deliberately not the same words as skipOpen: the row asks the question, the screen is the place that answers it.
  ///
  /// In en, this message translates to:
  /// **'Absences left'**
  String get skipScreenTitle;

  /// The headline figure: absences still available before the limit.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String skipRemaining(String count);

  /// Sits under skipRemaining and names the denominator.
  ///
  /// In en, this message translates to:
  /// **'of {limit} allowed this semester'**
  String skipRemainingOf(int limit);

  /// Shown instead of a budget when the allowance is exactly used up.
  ///
  /// In en, this message translates to:
  /// **'Nothing left. Every absence from here is past the limit.'**
  String get skipSpent;

  /// Shown when the register already counts more absences than the limit allows.
  ///
  /// In en, this message translates to:
  /// **'You are {count} past the limit.'**
  String skipOverBy(String count);

  /// What the remaining allowance buys, counted off the real days ahead rather than an average.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not one more full day off} =1{That is 1 more full day off} other{That is {count} more full days off}}'**
  String skipAffordableDays(int count);

  /// Header over the per-subject totals at the top of the Absences screen.
  ///
  /// In en, this message translates to:
  /// **'By subject'**
  String get absencesBySubjectTitle;

  /// Header over the dated list on the Absences screen, under the per-subject totals. Says how many rows follow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The one lesson} other{All {count} lessons}}'**
  String absencesEveryOne(int count);

  /// Under a subject's absence count: how many lessons that subject has this semester, so one missed in twelve reads differently from one in sixty.
  ///
  /// In en, this message translates to:
  /// **'of {total} lessons'**
  String absencesSubjectOf(int total);

  /// Title of the card that spreads the remaining allowance over the teaching days ahead.
  ///
  /// In en, this message translates to:
  /// **'A pace that lasts'**
  String get skipPaceTitle;

  /// The pace card when the allowance is already used up.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to spend'**
  String get skipPaceNone;

  /// The pace when the allowance stretches to at least one lesson on every teaching day.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lesson a day} other{{count} lessons a day}}'**
  String skipPaceDaily(int count);

  /// The pace when the allowance buys between half a lesson and a whole one each teaching day. Saying “1 a day” would be more than it buys and “1 every 2 days” barely half of it.
  ///
  /// In en, this message translates to:
  /// **'Nearly 1 lesson a day'**
  String get skipPaceNearlyDaily;

  /// The pace when the allowance does not stretch to one a day. Always two days or more.
  ///
  /// In en, this message translates to:
  /// **'1 lesson every {days} teaching days'**
  String skipPaceEvery(int days);

  /// The pace when the allowance covers every lesson between now and the horizon.
  ///
  /// In en, this message translates to:
  /// **'Every lesson left'**
  String get skipPaceAll;

  /// Names the horizon the pace is worked out to.
  ///
  /// In en, this message translates to:
  /// **'until the semester ends on {date}'**
  String skipPaceUntilSemester(String date);

  /// Empty state when the published timetable has nothing left to miss.
  ///
  /// In en, this message translates to:
  /// **'No more lessons ahead'**
  String get skipNothingAhead;

  /// The line under skipNothingAhead.
  ///
  /// In en, this message translates to:
  /// **'There is nothing further on the timetable the portal has published.'**
  String get skipNothingAheadSub;

  /// The same as settingsTestBlocked, by the path an iPhone actually has. Naming the wrong Settings screen is worse than naming none.
  ///
  /// In en, this message translates to:
  /// **'iOS is blocking notifications for Unify. Turn them on in Settings → Notifications → Unify.'**
  String get settingsTestBlockedIos;

  /// Heading on the screen an out-of-date build cannot get past. Says what has to happen rather than what has gone wrong — nothing here is the student's doing.
  ///
  /// In en, this message translates to:
  /// **'Unify needs updating'**
  String get updateBlockedTitle;

  /// Why the app has stopped, in the only terms that matter to a student: their timetable, and whether their data survives. Shown when the portal sent no message of its own.
  ///
  /// In en, this message translates to:
  /// **'This version can no longer read your timetable correctly. Updating takes a moment and nothing of yours is lost.'**
  String get updateBlockedBody;

  /// The two version numbers, so a student who has just updated and still sees this screen can say which build they are on.
  ///
  /// In en, this message translates to:
  /// **'You have {installed}. Unify needs {needed}.'**
  String updateVersions(String installed, String needed);

  /// The button that opens the store page.
  ///
  /// In en, this message translates to:
  /// **'Update Unify'**
  String get updateAction;

  /// What to do when the portal sent no link. Names the store this phone actually has — see settingsTestBlockedIos for the same reasoning.
  ///
  /// In en, this message translates to:
  /// **'Open Google Play and update Unify.'**
  String get updateHintAndroid;

  /// updateHintAndroid, by the route an iPhone has.
  ///
  /// In en, this message translates to:
  /// **'Open the App Store and update Unify.'**
  String get updateHintIos;

  /// Eyebrow on the dismissible card for an optional update.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// The body of the optional-update card. One line: the store has the release notes and this is not the place for them.
  ///
  /// In en, this message translates to:
  /// **'Unify {version} is out.'**
  String updateAvailableBody(String version);

  /// Waves the optional-update card away until there is a newer release than this one.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// Profile row that opens the published terms. Sits under the privacy policy row; both open the same page until there are two pages.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get termsOpen;

  /// Bottom tab label.
  ///
  /// In en, this message translates to:
  /// **'Grades'**
  String get tabGrades;

  /// Large title on the Grades screen.
  ///
  /// In en, this message translates to:
  /// **'Grades'**
  String get gradesTitle;

  /// Under the Grades title: how much this semester is.
  ///
  /// In en, this message translates to:
  /// **'{courses} courses · {credits} credits'**
  String gradesSummary(String courses, String credits);

  /// Under a course's points. Every course is marked out of a hundred, whatever its credits.
  ///
  /// In en, this message translates to:
  /// **'of 100'**
  String get gradesOfHundred;

  /// Instead of a score, on a course that is not marked out of a hundred. Physical Education is one.
  ///
  /// In en, this message translates to:
  /// **'Pass / fail'**
  String get gradesPassFail;

  /// Legend under the list, for the filled part of the bar.
  ///
  /// In en, this message translates to:
  /// **'earned'**
  String get gradesEarned;

  /// Legend: marks that were available and are gone.
  ///
  /// In en, this message translates to:
  /// **'lost'**
  String get gradesLost;

  /// Legend: components not marked yet.
  ///
  /// In en, this message translates to:
  /// **'still ahead'**
  String get gradesAhead;

  /// Beside the big figure on a course, while the course is in progress.
  ///
  /// In en, this message translates to:
  /// **'of 100 so far'**
  String get gradesSoFar;

  /// The sentence that stops a part-marked course reading as a failure. The best and worst a student can still finish on.
  ///
  /// In en, this message translates to:
  /// **'{open} points are still ahead of you. Full marks on the rest finishes on {max}; nothing finishes on {min}.'**
  String gradesCeiling(String open, String max, String min);

  /// Under a component's name.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of the course'**
  String gradesWeight(String percent);

  /// A component with no mark yet.
  ///
  /// In en, this message translates to:
  /// **'not graded'**
  String get gradesNotGraded;

  /// Beside an unmarked component: what it is still worth.
  ///
  /// In en, this message translates to:
  /// **'{points} pts to play for'**
  String gradesToPlayFor(String points);

  /// What a marked component added to the course's hundred. Not the same number as the mark itself, which is the thing students get wrong.
  ///
  /// In en, this message translates to:
  /// **'+{points} pts'**
  String gradesContributes(String points);

  /// A component's own mark, on its own scale.
  ///
  /// In en, this message translates to:
  /// **'{score} / {max}'**
  String gradesScoreOf(String score, String max);

  /// Centred empty state when the semester has courses but nothing is graded.
  ///
  /// In en, this message translates to:
  /// **'No marks yet'**
  String get gradesNothingYet;

  /// Centred empty state when the portal could not be reached, or has no grades endpoint. Deliberately not "pull down to try again": the screen already pulls to refresh, and a student who cannot reach the portal cannot fix that by being told to try harder.
  ///
  /// In en, this message translates to:
  /// **'Marks are not available yet'**
  String get gradesUnavailableTitle;

  /// Under gradesUnavailableTitle. One line.
  ///
  /// In en, this message translates to:
  /// **'Try again later.'**
  String get gradesUnavailableBody;

  /// In the line under a course title.
  ///
  /// In en, this message translates to:
  /// **'{credits} credits'**
  String gradesSummaryCredits(String credits);

  /// Chip: order the courses with the least room left at the top.
  ///
  /// In en, this message translates to:
  /// **'Needs work'**
  String get gradesSortAttention;

  /// Chip: the portal's own order, which is alphabetical by code.
  ///
  /// In en, this message translates to:
  /// **'A–Z'**
  String get gradesSortAZ;

  /// On a course that has lost marks. Says the best it can still finish on, which the running total alone does not.
  ///
  /// In en, this message translates to:
  /// **'can still reach {max}'**
  String gradesCanReach(String max);

  /// On the course screen. The attendance that could stop a student sitting this exam, beside the marks it would cost them.
  ///
  /// In en, this message translates to:
  /// **'{absent} absences in this course'**
  String gradesAbsences(String absent);

  /// Large title on the study plan screen.
  ///
  /// In en, this message translates to:
  /// **'Study plan'**
  String get planTitle;

  /// Row at the end of the Grades list that opens the whole degree.
  ///
  /// In en, this message translates to:
  /// **'Study plan'**
  String get planOpen;

  /// Under the Study plan row.
  ///
  /// In en, this message translates to:
  /// **'Every semester of the degree'**
  String get planSubtitle;

  /// Section heading on the study plan.
  ///
  /// In en, this message translates to:
  /// **'Semester {number}'**
  String planSemester(String number);

  /// Shown instead of a figure while every course is still in progress — a zero would be wrong.
  ///
  /// In en, this message translates to:
  /// **'A GPA appears once a course finishes.'**
  String get planGpaNone;

  /// Short badge for a course still being taught. The portal's own abbreviation.
  ///
  /// In en, this message translates to:
  /// **'IP'**
  String get planInProgress;

  /// Short badge for a pass/fail course.
  ///
  /// In en, this message translates to:
  /// **'PASS'**
  String get planPass;

  /// Notification title when a new mark appears.
  ///
  /// In en, this message translates to:
  /// **'{component} is out for {course}'**
  String gradesMarkArrived(String component, String course);

  /// Notification body. Both numbers, because they are different and students confuse them.
  ///
  /// In en, this message translates to:
  /// **'{score} / {max} — {points} points of the course.'**
  String gradesMarkArrivedBody(String score, String max, String points);

  /// Notification title when more than one mark arrives at once, so a student is not given five notifications.
  ///
  /// In en, this message translates to:
  /// **'{count} new marks'**
  String gradesMarksArrived(String count);

  /// Android notification channel name.
  ///
  /// In en, this message translates to:
  /// **'New marks'**
  String get gradesChannelName;

  /// Android notification channel description.
  ///
  /// In en, this message translates to:
  /// **'When a mark appears on the portal.'**
  String get gradesChannelBody;

  /// Toggle in Settings.
  ///
  /// In en, this message translates to:
  /// **'New marks'**
  String get settingsMarkAlerts;

  /// Under the New marks toggle.
  ///
  /// In en, this message translates to:
  /// **'Tell me when a mark appears.'**
  String get settingsMarkAlertsBody;

  /// Under gradesNothingYet.
  ///
  /// In en, this message translates to:
  /// **'They appear here as soon as your teachers publish them.'**
  String get gradesNothingYetBody;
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
