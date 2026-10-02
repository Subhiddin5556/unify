import 'dates.dart';
import 'models/course.dart';

/// Which week of the semester a date falls in, and whether that week is odd.
///
/// Named for the semester rather than for parity, because [WeekParity] is
/// already the enum a lesson carries (all / odd / even). This answers the other
/// question: given a date, which week is it, and is that week an odd one?
///
/// Readme §7: week 1 is the Monday–Sunday week containing the semester start
/// date, and odd weeks are 1, 3, 5 and so on. Universities disagree about which
/// way to count, so [Semester.week1IsOdd] flips it.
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

  /// Whether [date] falls in an odd week, as this semester counts them.
  static bool isOdd(DateTime date, Semester semester) {
    final bool naturallyOdd = weekNumber(date, semester).isOdd;
    return semester.week1IsOdd ? naturallyOdd : !naturallyOdd;
  }
}
