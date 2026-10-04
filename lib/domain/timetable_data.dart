import 'package:meta/meta.dart';

import 'academic_period.dart';
import 'models/course.dart';
import 'models/feed.dart';
import 'models/timetable.dart';

/// Everything needed to resolve any date for one course.
///
/// Repositories hand this over whole, and `resolveDay` is pure over it, so the
/// screens, the home screen widget and the reminder planner all compute from the
/// same input and cannot disagree.
@immutable
final class TimetableData {
  const TimetableData({
    this.semester,
    this.holidays = const <Holiday>[],
    this.periods = const <AcademicPeriod>[],
    this.lessons = const <Lesson>[],
    this.changes = const <LessonChange>[],
    this.bellPeriods = const <BellPeriod>[],
    this.announcements = const <Announcement>[],
  });

  /// Null when no semester has been set up yet. The resolver then shows lessons
  /// without parity, because nothing anchors odd and even weeks.
  final Semester? semester;

  final List<Holiday> holidays;

  /// The university's published year: orientation, teaching, midterms, exams.
  /// Empty until an admin loads the calendar, and the app simply says nothing.
  final List<AcademicPeriod> periods;

  /// The weekly timetable.
  final List<Lesson> lessons;

  /// One-day overrides.
  final List<LessonChange> changes;

  final List<BellPeriod> bellPeriods;
  final List<Announcement> announcements;

  TimetableData copyWith({
    Semester? semester,
    List<Holiday>? holidays,
    List<AcademicPeriod>? periods,
    List<Lesson>? lessons,
    List<LessonChange>? changes,
    List<BellPeriod>? bellPeriods,
    List<Announcement>? announcements,
  }) => TimetableData(
    semester: semester ?? this.semester,
    holidays: holidays ?? this.holidays,
    periods: periods ?? this.periods,
    lessons: lessons ?? this.lessons,
    changes: changes ?? this.changes,
    bellPeriods: bellPeriods ?? this.bellPeriods,
    announcements: announcements ?? this.announcements,
  );

  bool get isEmpty => lessons.isEmpty && changes.isEmpty;
}
