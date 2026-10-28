import 'dates.dart';
import 'models/semester.dart';

/// Which week of the semester a date falls in.
///
/// `docs/portal-api.md`: week 1 is the Monday–Sunday week containing the semester start
/// date. The portal anchors that start date, so "week 7" means the same thing
/// on Today, in Week's header and in a notification.
///
/// Odd and even weeks used to live here too. They were how a fortnightly
/// lesson was placed on a calendar from a weekly grid; the portal sends every
/// lesson on its own date, so there is nothing left for parity to decide.
abstract final class SemesterWeeks {
  /// 1-based week of the semester. Weeks before the start are 0 or negative, so
  /// callers that care should check the semester range first.
  static int weekNumber(DateTime date, Semester semester) {
    final int days = Dates.between(
      Dates.startOfWeek(semester.startDate),
      Dates.startOfWeek(date),
    );
    // Floor division, so dates before the semester count backwards sensibly.
    return (days / 7).floor() + 1;
  }
}
