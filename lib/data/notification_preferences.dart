import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/local_time.dart';

/// What a student has asked to be told, and when.
///
/// Readme §9: the evening summary defaults to 20:00 and the before-class
/// reminder to 10 minutes. Both are local notifications, so these settings are
/// the whole of the configuration — there is nothing to sync.
@immutable
final class NotificationPrefs {
  const NotificationPrefs({
    this.dailySummary = true,
    this.summaryTime = const LocalTime(20, 0),
    this.beforeClass = true,
    this.minutesBefore = 10,
  });

  static const NotificationPrefs defaults = NotificationPrefs();

  /// The only lead times offered. A free-text field here would be a way to
  /// choose something that does not work.
  static const List<int> leadTimeChoices = <int>[5, 10, 15, 30];

  final bool dailySummary;
  final LocalTime summaryTime;
  final bool beforeClass;
  final int minutesBefore;

  NotificationPrefs copyWith({
    bool? dailySummary,
    LocalTime? summaryTime,
    bool? beforeClass,
    int? minutesBefore,
  }) => NotificationPrefs(
    dailySummary: dailySummary ?? this.dailySummary,
    summaryTime: summaryTime ?? this.summaryTime,
    beforeClass: beforeClass ?? this.beforeClass,
    minutesBefore: minutesBefore ?? this.minutesBefore,
  );

  @override
  bool operator ==(Object other) =>
      other is NotificationPrefs &&
      other.dailySummary == dailySummary &&
      other.summaryTime == summaryTime &&
      other.beforeClass == beforeClass &&
      other.minutesBefore == minutesBefore;

  @override
  int get hashCode =>
      Object.hash(dailySummary, summaryTime, beforeClass, minutesBefore);
}

/// Reads and writes [NotificationPrefs].
class NotificationPrefsStore {
  NotificationPrefsStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const String _summaryKey = 'unify.notify.summary';
  static const String _summaryTimeKey = 'unify.notify.summary_minutes';
  static const String _beforeKey = 'unify.notify.before';
  static const String _beforeMinutesKey = 'unify.notify.before_minutes';

  Future<NotificationPrefs> load() async {
    const NotificationPrefs d = NotificationPrefs.defaults;
    final int summaryMinutes =
        await _prefs.getInt(_summaryTimeKey) ??
        d.summaryTime.minutesFromMidnight;
    return NotificationPrefs(
      dailySummary: await _prefs.getBool(_summaryKey) ?? d.dailySummary,
      summaryTime: LocalTime.fromMinutes(summaryMinutes),
      beforeClass: await _prefs.getBool(_beforeKey) ?? d.beforeClass,
      minutesBefore:
          await _prefs.getInt(_beforeMinutesKey) ?? d.minutesBefore,
    );
  }

  Future<void> save(NotificationPrefs prefs) async {
    await _prefs.setBool(_summaryKey, prefs.dailySummary);
    await _prefs.setInt(
      _summaryTimeKey,
      prefs.summaryTime.minutesFromMidnight,
    );
    await _prefs.setBool(_beforeKey, prefs.beforeClass);
    await _prefs.setInt(_beforeMinutesKey, prefs.minutesBefore);
  }
}


/// When the Updates feed was last looked at.
///
/// Readme §6.2: unread items carry a blue dot. "Unread" is simply "newer than
/// the last time the feed was open" — there is no per-item state to keep in
/// step, and nothing to sync.
class UpdatesSeenStore {
  UpdatesSeenStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const String _key = 'unify.updates.last_seen';

  Future<DateTime?> load() async {
    try {
      final int? millis = await _prefs.getInt(_key);
      return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
    } on Object {
      // Not knowing when the feed was last read is worth a few stray dots. It
      // is not worth an error, and it must never cost the feed itself.
      return null;
    }
  }

  Future<void> save(DateTime at) async {
    try {
      await _prefs.setInt(_key, at.millisecondsSinceEpoch);
    } on Object {
      // The dots will come back next launch. Nothing else is affected.
    }
  }
}
