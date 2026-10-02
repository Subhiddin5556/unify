/// Date arithmetic that is safe across daylight-saving changes.
///
/// Unify works in local wall-clock time, where a "day" is not always 24 hours.
/// Subtracting two local `DateTime`s and reading `inDays` quietly returns 6 for a
/// week that crosses a DST boundary, which would shift a student's whole
/// odd/even week. Everything here counts calendar days instead.
abstract final class Dates {
  /// Strips the time, keeping the local calendar day.
  static DateTime only(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Whole calendar days from [from] to [to]. Negative if [to] is earlier.
  ///
  /// Counted in UTC, which has no DST, so a day is always exactly a day.
  static int between(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day)
          .difference(DateTime.utc(from.year, from.month, from.day))
          .inDays;

  /// The Monday of [date]'s week. Weeks start on Monday.
  static DateTime startOfWeek(DateTime date) =>
      DateTime(date.year, date.month, date.day - (date.weekday - 1));

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// True when [date] falls in `[from, to]`, both inclusive, ignoring time.
  static bool inRange(DateTime date, DateTime from, DateTime to) =>
      between(from, date) >= 0 && between(date, to) >= 0;

  /// `2026-10-02`. Stable across time zones, so it is safe in cache and
  /// notification keys.
  static String key(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static DateTime addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);
}
