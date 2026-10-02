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
  /// **'{minutes} min break'**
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
  /// **'{count} classes · first at {time} · {subject}'**
  String tomorrowSummary(int count, String time, String subject);

  /// The Tomorrow card when there is a single class.
  ///
  /// In en, this message translates to:
  /// **'1 class · {time} · {subject}'**
  String tomorrowOne(String time, String subject);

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
