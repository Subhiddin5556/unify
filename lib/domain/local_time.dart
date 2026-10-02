import 'package:meta/meta.dart';

/// A wall-clock time of day, with no date and no time zone.
///
/// Unify is a 24-hour app: every time it shows is the local wall-clock time on
/// the device, which is exactly what a printed timetable means. Keeping that in
/// its own type — rather than reaching for `DateTime` or Flutter's `TimeOfDay` —
/// keeps the domain free of Flutter and free of time-zone arithmetic.
@immutable
final class LocalTime implements Comparable<LocalTime> {
  const LocalTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24, 'hour must be 0–23'),
      assert(minute >= 0 && minute < 60, 'minute must be 0–59');

  factory LocalTime.fromMinutes(int minutesFromMidnight) {
    final int m = minutesFromMidnight % (24 * 60);
    return LocalTime(m ~/ 60, m % 60);
  }

  /// The time part of [dateTime], in its own zone.
  factory LocalTime.from(DateTime dateTime) =>
      LocalTime(dateTime.hour, dateTime.minute);

  final int hour;
  final int minute;

  int get minutesFromMidnight => hour * 60 + minute;

  /// Parses the time formats a timetable is realistically written in:
  /// `08:00`, `8:00`, `8.00`, `08.00`, and `08:00:00` as spreadsheets export it.
  ///
  /// Returns null rather than throwing, so the import validator can report the
  /// row number instead of unwinding.
  static LocalTime? tryParse(String input) {
    final String text = input.trim();
    if (text.isEmpty) {
      return null;
    }
    final RegExpMatch? match = _pattern.firstMatch(text);
    if (match == null) {
      return null;
    }
    final int? hour = int.tryParse(match.group(1)!);
    final int? minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return LocalTime(hour, minute);
  }

  static final RegExp _pattern = RegExp(
    r'^(\d{1,2})[:.](\d{2})(?:[:.]\d{2})?$',
  );

  /// `08:00` — always zero-padded, always 24-hour.
  String format() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// This time on [date], as a local `DateTime`.
  DateTime onDate(DateTime date) =>
      DateTime(date.year, date.month, date.day, hour, minute);

  LocalTime plusMinutes(int minutes) =>
      LocalTime.fromMinutes(minutesFromMidnight + minutes);

  bool operator <(LocalTime other) =>
      minutesFromMidnight < other.minutesFromMidnight;
  bool operator <=(LocalTime other) =>
      minutesFromMidnight <= other.minutesFromMidnight;
  bool operator >(LocalTime other) =>
      minutesFromMidnight > other.minutesFromMidnight;
  bool operator >=(LocalTime other) =>
      minutesFromMidnight >= other.minutesFromMidnight;

  @override
  int compareTo(LocalTime other) =>
      minutesFromMidnight.compareTo(other.minutesFromMidnight);

  @override
  bool operator ==(Object other) =>
      other is LocalTime &&
      other.hour == hour &&
      other.minute == minute;

  @override
  int get hashCode => minutesFromMidnight;

  @override
  String toString() => format();
}

/// Whole minutes between two wall-clock times on the same day.
int minutesBetween(LocalTime from, LocalTime to) =>
    to.minutesFromMidnight - from.minutesFromMidnight;
