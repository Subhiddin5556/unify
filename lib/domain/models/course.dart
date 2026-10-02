import 'package:meta/meta.dart';

import '../local_time.dart';

/// One student group — "Computer Science · Year 2 · Group A".
///
/// One course code opens exactly one of these. A group may split into
/// subgroups 1 and 2 for labs and languages.
@immutable
final class Course {
  const Course({
    required this.id,
    required this.shortName,
    required this.title,
    this.joinCode,
    this.hasSubgroups = false,
    this.archived = false,
    this.studentCount,
    required this.updatedAt,
  });

  final String id;

  /// What the import file refers to the course by, e.g. `CS-2A`.
  final String shortName;

  /// The full human name shown to students.
  final String title;

  /// Six characters. **Null for students** — row-level security never lets a
  /// student read a join code, including their own course's.
  final String? joinCode;

  final bool hasSubgroups;
  final bool archived;

  /// Admin-only. Null when not known.
  final int? studentCount;

  final DateTime updatedAt;

  Course copyWith({
    String? shortName,
    String? title,
    String? joinCode,
    bool? hasSubgroups,
    bool? archived,
    int? studentCount,
    DateTime? updatedAt,
  }) => Course(
    id: id,
    shortName: shortName ?? this.shortName,
    title: title ?? this.title,
    joinCode: joinCode ?? this.joinCode,
    hasSubgroups: hasSubgroups ?? this.hasSubgroups,
    archived: archived ?? this.archived,
    studentCount: studentCount ?? this.studentCount,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Course &&
      other.id == id &&
      other.shortName == shortName &&
      other.title == title &&
      other.joinCode == joinCode &&
      other.hasSubgroups == hasSubgroups &&
      other.archived == archived &&
      other.studentCount == studentCount &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    shortName,
    title,
    joinCode,
    hasSubgroups,
    archived,
    studentCount,
    updatedAt,
  );

  @override
  String toString() => 'Course($shortName, $title)';
}

/// Which course a device belongs to, and which subgroup within it.
@immutable
final class Membership {
  const Membership({
    required this.courseId,
    this.subgroup = 0,
    this.joinedAt,
  });

  final String courseId;

  /// 0 = the whole group.
  final int subgroup;

  final DateTime? joinedAt;

  Membership copyWith({int? subgroup}) => Membership(
    courseId: courseId,
    subgroup: subgroup ?? this.subgroup,
    joinedAt: joinedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Membership &&
      other.courseId == courseId &&
      other.subgroup == subgroup;

  @override
  int get hashCode => Object.hash(courseId, subgroup);

  @override
  String toString() => 'Membership($courseId, subgroup $subgroup)';
}

/// The teaching period the whole app is anchored to.
///
/// Week 1 is the Monday–Sunday week containing [startDate]; odd weeks are 1, 3,
/// 5 and so on. [week1IsOdd] lets the admin flip that, because universities
/// disagree about which way to count.
@immutable
final class Semester {
  const Semester({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.week1IsOdd = true,
    this.isCurrent = true,
  });

  final String id;
  final String name;

  /// Date-only.
  final DateTime startDate;

  /// Date-only, inclusive.
  final DateTime endDate;

  final bool week1IsOdd;
  final bool isCurrent;

  Semester copyWith({
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    bool? week1IsOdd,
    bool? isCurrent,
  }) => Semester(
    id: id,
    name: name ?? this.name,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    week1IsOdd: week1IsOdd ?? this.week1IsOdd,
    isCurrent: isCurrent ?? this.isCurrent,
  );

  @override
  bool operator ==(Object other) =>
      other is Semester &&
      other.id == id &&
      other.name == name &&
      other.startDate == startDate &&
      other.endDate == endDate &&
      other.week1IsOdd == week1IsOdd &&
      other.isCurrent == isCurrent;

  @override
  int get hashCode =>
      Object.hash(id, name, startDate, endDate, week1IsOdd, isCurrent);

  @override
  String toString() => 'Semester($name, $startDate–$endDate)';
}

/// A run of days with no classes, shown with its name.
@immutable
final class Holiday {
  const Holiday({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.semesterId,
  });

  final String id;
  final String name;

  /// Date-only.
  final DateTime startDate;

  /// Date-only, inclusive — a one-day holiday has the same start and end.
  final DateTime endDate;

  final String? semesterId;

  bool covers(DateTime date) =>
      !date.isBefore(startDate) && !date.isAfter(endDate);

  @override
  bool operator ==(Object other) =>
      other is Holiday &&
      other.id == id &&
      other.name == name &&
      other.startDate == startDate &&
      other.endDate == endDate;

  @override
  int get hashCode => Object.hash(id, name, startDate, endDate);

  @override
  String toString() => 'Holiday($name, $startDate–$endDate)';
}

/// The university's bell schedule, as a whole.
@immutable
final class BellSchedule {
  const BellSchedule(this.periods);

  final List<({int number, LocalTime start, LocalTime end})> periods;

  bool matches(LocalTime start, LocalTime end) => periods.any(
    (({int number, LocalTime start, LocalTime end}) p) =>
        p.start == start && p.end == end,
  );
}
