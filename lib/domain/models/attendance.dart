import 'package:meta/meta.dart';

/// What the register says about one student at one lesson.
///
/// `notMarked` is not "absent": most of a semester is unmarked at any moment,
/// because the lesson hasn't happened yet or the teacher hasn't filled it in.
/// Treating the two as the same is how an attendance screen tells an honest
/// student they are at 18%.
enum AttendanceStatus {
  present,
  absent,
  late,
  excused,
  notMarked;

  /// The portal sends `"present"`, `"absent"`, `"late"`, `"excused"`, or null.
  /// Anything unrecognised is [notMarked] rather than an error: a register that
  /// grows a sixth state must not stop the timetable from drawing.
  static AttendanceStatus parse(Object? raw) {
    final String text = (raw ?? '').toString().trim().toLowerCase();
    return switch (text) {
      'present' || 'p' || 'here' => present,
      'absent' || 'a' || 'missed' => absent,
      'late' || 'l' || 'tardy' => late,
      'excused' || 'e' || 'exempt' => excused,
      _ => notMarked,
    };
  }

  bool get isMarked => this != notMarked;

  /// The student was in the room. Late still counts — they were there.
  bool get wasThere => this == present || this == late;

  /// Counts against them.
  bool get wasMissed => this == absent;
}

/// One lesson's register entry.
@immutable
final class AttendanceMark {
  const AttendanceMark({required this.status, this.note});

  static const AttendanceMark unmarked = AttendanceMark(
    status: AttendanceStatus.notMarked,
  );

  final AttendanceStatus status;

  /// What the teacher typed, when they typed anything. Shown as given — it is
  /// their words about this student, and paraphrasing it would be worse.
  final String? note;

  bool get isMarked => status.isMarked;
  bool get hasNote => (note ?? '').trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is AttendanceMark && other.status == status && other.note == note;

  @override
  int get hashCode => Object.hash(status, note);

  @override
  String toString() => 'AttendanceMark(${status.name})';
}

/// A whole semester of one subject, counted.
///
/// The portal also sends its own percentages, and they are not used. They
/// divide by every lesson of the semester, including the ones that haven't
/// happened — so a student who has attended all seventeen of their marked
/// Biotechnology lessons is shown "18%". [rate] divides by the lessons someone
/// actually took a decision about, which is the only number that means
/// anything in week six.
@immutable
final class CourseAttendance {
  const CourseAttendance({
    required this.courseCode,
    required this.courseName,
    this.present = 0,
    this.absent = 0,
    this.late = 0,
    this.excused = 0,
    this.notMarked = 0,
    this.total = 0,
  });

  /// `SS 201`, or null when the portal gave only a name.
  final String? courseCode;
  final String courseName;

  final int present;
  final int absent;
  final int late;
  final int excused;
  final int notMarked;

  /// Every lesson of the semester, marked or not.
  final int total;

  /// Lessons with a decision recorded against them.
  int get marked => present + absent + late + excused;

  /// Lessons the student was expected at. An excused absence is waived, so it
  /// is neither attended nor missed — counting it either way is unfair in one
  /// direction or the other.
  int get expected => present + absent + late;

  int get attended => present + late;

  /// 0–1, or null when nothing is marked yet and a percentage would be a
  /// number invented out of no data.
  double? get rate => expected == 0 ? null : attended / expected;

  /// Whole percent, for the one place that shows it.
  int? get percent => rate == null ? null : (rate! * 100).round();

  bool get hasAnyRecord => marked > 0;

  /// True while most of the semester is still unmarked — the screen stays
  /// quiet about a rate built on three lessons.
  bool get isMostlyUnmarked => total > 0 && marked * 4 < total;

  String get label => courseCode == null ? courseName : '$courseCode $courseName';

  @override
  bool operator ==(Object other) =>
      other is CourseAttendance &&
      other.courseCode == courseCode &&
      other.courseName == courseName &&
      other.present == present &&
      other.absent == absent &&
      other.late == late &&
      other.excused == excused &&
      other.notMarked == notMarked &&
      other.total == total;

  @override
  int get hashCode => Object.hash(
    courseCode,
    courseName,
    present,
    absent,
    late,
    excused,
    notMarked,
    total,
  );

  @override
  String toString() =>
      'CourseAttendance($label, $attended/$expected, $notMarked unmarked)';
}
