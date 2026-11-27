import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/local_time.dart';

/// What a student has asked to be told, and when.
///
/// the evening summary defaults to 20:00 and the before-class
/// reminder to 10 minutes. Both are local notifications, so these settings are
/// the whole of the configuration — there is nothing to sync.
@immutable
final class NotificationPrefs {
  const NotificationPrefs({
    this.dailySummary = true,
    this.summaryTime = const LocalTime(20, 0),
    this.beforeClass = true,
    this.minutesBefore = 10,
    this.newMarks = true,
  });

  static const NotificationPrefs defaults = NotificationPrefs();

  /// The only lead times offered. A free-text field here would be a way to
  /// choose something that does not work.
  static const List<int> leadTimeChoices = <int>[5, 10, 15, 30];

  final bool dailySummary;
  final LocalTime summaryTime;
  final bool beforeClass;
  final int minutesBefore;

  /// Tell me when a mark appears on the portal.
  ///
  /// On by default, and the only notification here that is not about the
  /// timetable. A mark landing is the one thing in this app worth
  /// interrupting somebody for — a student refreshing the portal for three
  /// days waiting for a midterm is the behaviour it replaces.
  final bool newMarks;

  NotificationPrefs copyWith({
    bool? dailySummary,
    LocalTime? summaryTime,
    bool? beforeClass,
    int? minutesBefore,
    bool? newMarks,
  }) => NotificationPrefs(
    dailySummary: dailySummary ?? this.dailySummary,
    summaryTime: summaryTime ?? this.summaryTime,
    beforeClass: beforeClass ?? this.beforeClass,
    minutesBefore: minutesBefore ?? this.minutesBefore,
    newMarks: newMarks ?? this.newMarks,
  );

  @override
  bool operator ==(Object other) =>
      other is NotificationPrefs &&
      other.dailySummary == dailySummary &&
      other.summaryTime == summaryTime &&
      other.beforeClass == beforeClass &&
      other.minutesBefore == minutesBefore &&
      other.newMarks == newMarks;

  @override
  int get hashCode => Object.hash(
    dailySummary,
    summaryTime,
    beforeClass,
    minutesBefore,
    newMarks,
  );
}

/// Reads and writes [NotificationPrefs].
class NotificationPrefsStore {
  NotificationPrefsStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const String _summaryKey = 'unify.notify.summary';
  static const String _summaryTimeKey = 'unify.notify.summary_minutes';
  static const String _beforeKey = 'unify.notify.before';
  static const String _beforeMinutesKey = 'unify.notify.before_minutes';
  static const String _marksKey = 'unify.notify.marks';

  Future<NotificationPrefs> load() async {
    const NotificationPrefs d = NotificationPrefs.defaults;
    final int summaryMinutes =
        await _prefs.getInt(_summaryTimeKey) ??
        d.summaryTime.minutesFromMidnight;
    return NotificationPrefs(
      dailySummary: await _prefs.getBool(_summaryKey) ?? d.dailySummary,
      summaryTime: LocalTime.fromMinutes(summaryMinutes),
      beforeClass: await _prefs.getBool(_beforeKey) ?? d.beforeClass,
      minutesBefore: await _prefs.getInt(_beforeMinutesKey) ?? d.minutesBefore,
      newMarks: await _prefs.getBool(_marksKey) ?? d.newMarks,
    );
  }

  Future<void> save(NotificationPrefs prefs) async {
    await _prefs.setBool(_summaryKey, prefs.dailySummary);
    await _prefs.setInt(_summaryTimeKey, prefs.summaryTime.minutesFromMidnight);
    await _prefs.setBool(_beforeKey, prefs.beforeClass);
    await _prefs.setInt(_beforeMinutesKey, prefs.minutesBefore);
    await _prefs.setBool(_marksKey, prefs.newMarks);
  }
}

/// When the Updates feed was last looked at.
///
/// Which timetable changes this phone has already been told about.
///
/// The portal has no way to push anything, so the app finds out that a class
/// moved by comparing one sync against the last — and would then find out
/// again on the next launch, and the next. Keeping the keys it has announced
/// is what turns "what changed" into news rather than a standing complaint.
class ChangesToldStore {
  ChangesToldStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const String _key = 'unify.changes.told';

  /// More than this and the phone is remembering a timetable being rebuilt.
  static const int _limit = 80;

  Future<Set<String>> load() async {
    try {
      return (await _prefs.getStringList(_key) ?? const <String>[]).toSet();
    } on Object {
      // Not knowing costs one repeated notification, once. It must never cost
      // the sync itself.
      return <String>{};
    }
  }

  Future<void> save(Set<String> keys) async {
    try {
      final List<String> kept = keys.length > _limit
          ? keys.toList().sublist(keys.length - _limit)
          : keys.toList();
      await _prefs.setStringList(_key, kept);
    } on Object {
      // See load().
    }
  }

  /// Forgotten on sign-out. See [MarksToldStore.clear].
  Future<void> clear() async {
    try {
      await _prefs.remove(_key);
    } on Object {
      // A record that will not clear is not a reason to fail a sign-out.
    }
  }
}

/// Which marks this phone has already announced.
///
/// Same shape and the same reasoning as [ChangesToldStore]: the portal
/// cannot push, so news is a diff between two fetches, and a diff with no
/// memory repeats itself forever. `MarkKey` builds the keys.
class MarksToldStore {
  MarksToldStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const String _key = 'unify.marks.told';

  /// A semester is nine courses of three components. Several semesters of
  /// keys is still small, and the cap only exists so a phone that has been
  /// through a degree does not carry all of it.
  static const int _limit = 200;

  Future<Set<String>> load() async {
    try {
      return (await _prefs.getStringList(_key) ?? const <String>[]).toSet();
    } on Object {
      // Not knowing costs one repeated notification, once. It must never
      // cost the sync itself.
      return <String>{};
    }
  }

  Future<void> save(Set<String> keys) async {
    try {
      final List<String> kept = keys.length > _limit
          ? keys.toList().sublist(keys.length - _limit)
          : keys.toList();
      await _prefs.setStringList(_key, kept);
    } on Object {
      // See load().
    }
  }

  /// Forgotten on sign-out.
  ///
  /// These keys are one student's. Without this the next student to sign in
  /// on the same phone inherits them: [isFirstRun] is already false, so
  /// nothing primes the record quietly, and the first background check
  /// compares their mark book against somebody else's keys and announces
  /// every mark in it at once — which is precisely the burst [isFirstRun]
  /// exists to prevent.
  Future<void> clear() async {
    try {
      await _prefs.remove(_key);
    } on Object {
      // See above.
    }
  }

  /// True before this phone has ever recorded a mark.
  ///
  /// The first fetch primes the record without announcing anything.
  /// Otherwise installing the app in week nine delivers one notification per
  /// mark already on the portal, which is how a student learns to switch
  /// notifications off.
  Future<bool> get isFirstRun async {
    try {
      return await _prefs.getStringList(_key) == null;
    } on Object {
      return false;
    }
  }
}
