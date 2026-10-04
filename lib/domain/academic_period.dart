import 'package:meta/meta.dart';

import 'dates.dart';
import 'models/course.dart';

/// What kind of week it is, from the university's published year table.
///
/// The colours in that table are the whole vocabulary: an orientation week, a
/// run of teaching weeks, the two midterm checkpoints, the exam session, the
/// wrap-up, the break.
enum PeriodKind {
  orientation,
  teaching,
  midterm,
  exams,
  review,
  breakTime;

  /// The database spells the last one `break`, which is a keyword in Dart.
  static PeriodKind parse(String? value) => switch (value?.trim()) {
    'orientation' => PeriodKind.orientation,
    'midterm' => PeriodKind.midterm,
    'exams' => PeriodKind.exams,
    'review' => PeriodKind.review,
    'break' => PeriodKind.breakTime,
    _ => PeriodKind.teaching,
  };

  String get wireName => this == PeriodKind.breakTime ? 'break' : name;

  /// Whether it is worth telling a student about in advance.
  ///
  /// A teaching week needs no warning — it is the ordinary state of things —
  /// and neither does orientation, which you are already at. Midterms and
  /// exams are what people want notice of.
  bool get isWorthAnnouncing =>
      this == PeriodKind.midterm || this == PeriodKind.exams;
}

/// One run of weeks in the academic year.
@immutable
final class AcademicPeriod {
  const AcademicPeriod({
    required this.id,
    required this.kind,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.semesterId,
  });

  final String id;
  final PeriodKind kind;
  final String name;

  /// Date-only.
  final DateTime startDate;

  /// Date-only, inclusive.
  final DateTime endDate;

  final String? semesterId;

  bool contains(DateTime date) => Dates.inRange(date, startDate, endDate);

  /// How many days until it begins. Negative once it has.
  int daysUntil(DateTime from) =>
      Dates.between(Dates.only(from), Dates.only(startDate));

  /// Which week of it a date falls in, counting from one.
  int weekOf(DateTime date) =>
      Dates.between(Dates.only(startDate), Dates.only(date)) ~/ 7 + 1;

  /// How many whole weeks long it is, at least one.
  int get weeks =>
      (Dates.between(Dates.only(startDate), Dates.only(endDate)) + 1 + 6) ~/ 7;

  @override
  bool operator ==(Object other) =>
      other is AcademicPeriod &&
      other.id == id &&
      other.kind == kind &&
      other.name == name &&
      other.startDate == startDate &&
      other.endDate == endDate;

  @override
  int get hashCode => Object.hash(id, kind, name, startDate, endDate);
}

/// What the app has to say about the calendar on a given day, or nothing.
///
/// Nothing is the common answer, and the right one: an ordinary teaching week
/// in the middle of term earns no banner, because a banner that is always there
/// is furniture and stops being read.
@immutable
final class PeriodNotice {
  const PeriodNotice({
    required this.period,
    required this.isNow,
    required this.daysAway,
    this.week,
    this.weeks,
  });

  final AcademicPeriod period;

  /// True when it has started, false when it is still ahead.
  final bool isNow;

  /// Days until it starts. Zero once it has.
  final int daysAway;

  /// Which week of it today is, and how many there are. Only while it runs,
  /// and only when there is more than one — "week 1 of 1" tells nobody
  /// anything.
  final int? week;
  final int? weeks;
}

/// How far ahead a midterm or exam session is worth announcing.
///
/// Two weeks: long enough to be useful for revision, short enough that the
/// banner is not sitting there for a month being ignored.
const int kNoticeDays = 14;

/// The one thing worth saying about [date], if anything is.
///
/// Running periods win over upcoming ones — being in exams matters more than
/// the next thing after them — and a midterm or exam session within
/// [kNoticeDays] beats an ordinary teaching week that happens to be running.
PeriodNotice? periodNotice(DateTime date, List<AcademicPeriod> periods) {
  final DateTime today = Dates.only(date);

  AcademicPeriod? current;
  for (final AcademicPeriod period in periods) {
    if (period.contains(today)) {
      current = period;
      break;
    }
  }

  // Something worth warning about, soon.
  AcademicPeriod? soon;
  for (final AcademicPeriod period in periods) {
    if (!period.kind.isWorthAnnouncing) {
      continue;
    }
    final int away = period.daysUntil(today);
    if (away > 0 &&
        away <= kNoticeDays &&
        (soon == null || away < soon.daysUntil(today))) {
      soon = period;
    }
  }

  if (current != null && current.kind.isWorthAnnouncing) {
    final int weeks = current.weeks;
    return PeriodNotice(
      period: current,
      isNow: true,
      daysAway: 0,
      week: weeks > 1 ? current.weekOf(today) : null,
      weeks: weeks > 1 ? weeks : null,
    );
  }

  if (soon != null) {
    return PeriodNotice(
      period: soon,
      isNow: false,
      daysAway: soon.daysUntil(today),
    );
  }

  // A break or a wrap-up that is actually happening is worth saying, because
  // an empty timetable otherwise looks like a bug.
  if (current != null &&
      (current.kind == PeriodKind.breakTime ||
          current.kind == PeriodKind.review)) {
    return PeriodNotice(period: current, isNow: true, daysAway: 0);
  }

  return null;
}

/// The holiday covering [date], if any.
Holiday? holidayOn(DateTime date, List<Holiday> holidays) {
  final DateTime today = Dates.only(date);
  for (final Holiday holiday in holidays) {
    if (Dates.inRange(today, holiday.startDate, holiday.endDate)) {
      return holiday;
    }
  }
  return null;
}
