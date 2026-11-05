import 'dart:convert';

import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'widget_data.dart';

/// Hands the home screen widgets their timetable.
///
/// `docs/architecture.md`: there are two widgets on each platform — *Current
/// Lesson*, which is the ring and the countdown, and *Today's Lessons*, which
/// is the day as a list — and all four are fed from here, from one payload.
/// They are given the next week's lessons with absolute start and end
/// instants, every word they can draw, and nothing else. Which lesson is on,
/// how long is left of it and what comes after it are theirs to work out, from
/// the device's clock, with the app long since killed.
class WidgetBridge {
  const WidgetBridge();

  /// The key all four native widgets read.
  static const String dataKey = 'unify_widget';

  /// The receivers, named relative to the application id.
  ///
  /// `home_widget` resolves these as `"<applicationId>.$name"` and then
  /// `Class.forName`s them, so the `widget.` in front is not decoration: the
  /// receivers sit in a subpackage, and a bare `UnifyWidgetReceiver` resolves
  /// to a class that does not exist. That throws, `publish` swallows it the way
  /// it swallows everything, and the home screen quietly stops keeping up with
  /// the timetable. Relative rather than fully qualified so that changing the
  /// application id cannot break it again.
  ///
  /// [androidNowReceiver] keeps the name it has always had, so a widget already
  /// sitting on somebody's home screen survives the update and becomes the new
  /// *Current Lesson* rather than disappearing.
  static const String androidNowReceiver = 'widget.UnifyWidgetReceiver';
  static const String androidTodayReceiver = 'widget.UnifyTodayReceiver';

  /// The `kind`s the WidgetKit extension declares, which is what
  /// `WidgetCenter.reloadTimelines(ofKind:)` matches on. Each is a string in
  /// two places — here and in `UnifyWidget.swift` — and a mismatch is silent:
  /// iOS reloads a kind nothing answers to, and the widget goes on showing its
  /// last timeline until the system reloads it anyway.
  static const String iOSNowKind = 'UnifyWidget';
  static const String iOSTodayKind = 'UnifyTodayWidget';

  /// The App Group both the app and the widget extension are members of.
  ///
  /// This is how anything crosses between them on iOS: the extension is a
  /// separate process with its own container, and the only shared ground is
  /// this group's `UserDefaults`. It must match `com.apple.security.application-groups`
  /// in **both** `Runner.entitlements` and `UnifyWidget.entitlements`, and it
  /// must exist on the Apple Developer account the build is signed with — see
  /// `docs/development.md`, because a free personal team cannot create one and
  /// the failure arrives as a provisioning error rather than as anything about
  /// widgets.
  static const String appGroupId = 'group.com.application.unify';

  /// Publishes [snapshot] and asks both platforms to redraw both widgets.
  ///
  /// Never throws: a device with no widget on its home screen is the common
  /// case, and an iPhone whose entitlements do not carry the App Group is the
  /// next most common. Neither is worth failing a sync over.
  Future<void> publish(WidgetSnapshot snapshot) async {
    try {
      // iOS only, and required before the first write: without it the plugin
      // writes to the app's own `UserDefaults`, which the extension cannot
      // see, and the widget shows its placeholder for ever. A no-op on
      // Android.
      await HomeWidget.setAppGroupId(appGroupId);
      await HomeWidget.saveWidgetData<String>(
        dataKey,
        jsonEncode(snapshot.toJson()),
      );
      // One call per widget: `updateWidget` broadcasts to a single Android
      // receiver and reloads a single WidgetKit kind, so two widgets are two
      // calls. Awaited separately so a failure on one — an Android build whose
      // second receiver is not installed yet, say — cannot stop the other.
      await _update(
        androidName: androidNowReceiver,
        iOSName: iOSNowKind,
      );
      await _update(
        androidName: androidTodayReceiver,
        iOSName: iOSTodayKind,
      );
    } on Object {
      // No widget, no home screen access, an older Android, or an iOS build
      // whose App Group was never provisioned.
    }
  }

  Future<void> _update({
    required String androidName,
    required String iOSName,
  }) async {
    try {
      await HomeWidget.updateWidget(
        androidName: androidName,
        iOSName: iOSName,
      );
    } on Object {
      // See above.
    }
  }
}

/// Where a tap on a widget is meant to land.
///
/// Two facts in one place, because they are two halves of the same contract:
/// the URI the native side puts on its launch intent (`UnifyLaunch.kt`) or its
/// `widgetURL` (`UnifyWidget.swift`), and the route the app opens when it sees
/// one. `WidgetLaunch` in `lib/app/` is what reads them back.
///
/// The `homeWidget` query parameter is not decoration either: `home_widget`'s
/// iOS plugin only recognises a launch URL as *its* launch URL when one is
/// present, and ignores every other URL the app is opened with. Its value says
/// which widget was tapped, which keeps the two `PendingIntent`s distinct on
/// Android — they are compared on their data, not on their extras.
abstract final class WidgetLaunchUri {
  static const String scheme = 'unify';
  static const String host = 'widget';

  /// The query parameter `home_widget` looks for.
  static const String marker = 'homeWidget';

  /// `unify://widget/schedule/today?homeWidget=now`
  static const String fromNow = 'unify://widget/schedule/today?homeWidget=now';

  /// `unify://widget/schedule/today?homeWidget=today`
  static const String fromToday =
      'unify://widget/schedule/today?homeWidget=today';
}

/// Builds the payload for a moment in time, in the student's own language.
///
/// The one place the widgets' words are chosen, so the app shell and the
/// background task cannot word them differently. [locale] is only needed for
/// the weekday names, which come from the same `DateFormat.E` the day strip
/// uses.
WidgetSnapshot widgetSnapshotFor({
  required TimetableData data,
  required DateTime now,
  required L l10n,
  required String locale,
}) {
  final DateFormat weekday = DateFormat.E(locale);

  return buildWidgetSnapshot(
    data: data,
    now: now,
    words: widgetWordsFrom(l10n),
    describeRoom: (ResolvedLesson lesson) => _room(lesson, l10n),
    // The kind only when the portal's own label would otherwise be lost —
    // "Lecture" under every subject is noise on a screen this small, but a
    // lab or an exam changes where a student has to physically be.
    kindOf: (ResolvedLesson lesson) => switch (lesson.type) {
      LessonType.lecture => null,
      LessonType.other => lesson.typeLabel,
      _ => l10n.lessonType(lesson.type),
    },
    dayLabel: weekday.format,
    accentOf: (ResolvedLesson lesson) =>
        UColor.forSubject(lesson.subject).toARGB32(),
  );
}

/// Every string either widget can draw, read out of the ARB files.
WidgetWords widgetWordsFrom(L l10n) => WidgetWords(
  now: l10n.eyebrowNow,
  next: l10n.eyebrowNext,
  then: l10n.widgetThen,
  today: l10n.widgetToday,
  tomorrow: l10n.eyebrowTomorrow,
  minutesLeftOne: l10n.widgetMinutesLeftOne,
  minutesLeftMany: l10n.widgetMinutesLeftMany,
  // The app's own, from the middle of the Today ring. One string, two rings.
  minutesShort: l10n.minutesShort,
  endingNow: l10n.widgetEndingNow,
  untilTime: l10n.widgetUntilTime,
  firstLessonOne: l10n.widgetFirstLessonOne,
  firstLessonMany: l10n.widgetFirstLessonMany,
  firstLessonAt: l10n.widgetFirstLessonAt,
  breakOne: l10n.widgetBreakOne,
  breakMany: l10n.widgetBreakMany,
  nextUp: l10n.widgetNextUp,
  doneForToday: l10n.widgetDoneForToday,
  noLessonsToday: l10n.widgetNoLessonsToday,
  nothingComing: l10n.widgetNothingComing,
);

/// "Room 204", or the room's own name when the portal gave it one.
///
/// The same shape the lesson rows use, and the same test for it: a bare number
/// gets the word in front, anything that already reads like a place does not.
String? _room(ResolvedLesson lesson, L l10n) {
  final String? room = lesson.room;
  if (room == null || room.isEmpty) {
    return null;
  }
  final bool isBareNumber =
      !room.contains(' ') && room.contains(RegExp('[0-9]'));
  return isBareNumber ? l10n.roomNumber(room) : room;
}
