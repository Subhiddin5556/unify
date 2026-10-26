import 'package:meta/meta.dart';

/// Below this, the app says attendance is getting low.
const int kAttendanceLow = 75;

/// Below this, it says they risk being barred from exams.
const int kAttendanceCritical = 60;

/// Absence hours a student may accumulate before they can be barred from
/// exams.
///
/// The university's own figure, given by the owner; the portal does not
/// publish it. Whatever `absence_limit` the portal eventually sends wins over
/// this — see `TimetableData.absenceLimit`.
const int kDefaultAbsenceLimit = 36;

/// What a late arrival costs against the limit.
///
/// **Nothing**, which is the portal's own arithmetic. This was a whole absence
/// until a student held the app and the portal's web profile side by side and
/// the app said two more than the registry did. `attendance_summary` keeps
/// `late` in its own column, apart from `absent`, so counting the two together
/// was the app inventing a stricter rule than the university's and then
/// warning a student about it.
///
/// Left as a constant rather than deleted because it is the one place to
/// change if the registry ever says a late arrival is half an absence, or a
/// whole one.
const double kLateWeight = 0;

/// How close a student is to the absence limit.
///
/// The zones are shares of the limit rather than fixed counts, so a different
/// limit still divides sensibly: under half is safe, half to three quarters is
/// worth watching, three quarters and up is critical. Against the usual limit
/// of 36 that is 0–17, 18–26 and 27 upwards.
enum AbsenceStanding {
  safe,
  warning,
  critical;

  static AbsenceStanding of(double absences, int limit) {
    if (limit <= 0) {
      return AbsenceStanding.safe;
    }
    final double share = absences / limit;
    if (share >= 0.75) {
      return AbsenceStanding.critical;
    }
    if (share >= 0.5) {
      return AbsenceStanding.warning;
    }
    return AbsenceStanding.safe;
  }

  bool get needsSaying => this != AbsenceStanding.safe;
}

/// How a semester is going, as far as the register is concerned.
enum AttendanceStanding {
  /// Nothing marked yet. A percentage would be invented, so nothing is said.
  tooEarly,

  /// At or above [kAttendanceLow]. Nothing is said about this either: a banner
  /// that is always there is furniture.
  fine,

  /// Below [kAttendanceLow].
  low,

  /// Below [kAttendanceCritical].
  critical;

  bool get needsSaying => this == low || this == critical;
}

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
    this.fromPortal = true,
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

  /// Whether this row is the portal's own, from `attendance_summary`, rather
  /// than one the app counted off the timetable for a subject the portal left
  /// out.
  ///
  /// Both belong on a list of subjects — a subject missing from the summary is
  /// still a subject somebody is enrolled in. Only the portal's own rows are
  /// added up into the figure on Profile, because that figure exists to agree
  /// with the one the dean's office is looking at.
  final bool fromPortal;

  /// Lessons with a decision recorded against them.
  int get marked => present + absent + late + excused;

  /// Lessons the student was expected at. An excused absence is waived, so it
  /// is neither attended nor missed — counting it either way is unfair in one
  /// direction or the other.
  int get expected => present + absent + late;

  /// Lessons they were counted at.
  ///
  /// Late included: they were in the room. The portal keeps `late` in its own
  /// column rather than folding it into `absent`, and a rate that disagrees
  /// with the registry is worse than no rate — see [kLateWeight].
  int get attended => present + late;

  /// 0–1, or null when nothing is marked yet and a percentage would be a
  /// number invented out of no data.
  double? get rate => expected == 0 ? null : attended / expected;

  /// Absences counted against the limit: every absence, plus whatever a late
  /// arrival costs.
  double get absences => absent + late * kLateWeight;

  /// What the banner on Profile says, if anything.
  AttendanceStanding get standing {
    final int? value = percent;
    if (value == null) {
      return AttendanceStanding.tooEarly;
    }
    if (value < kAttendanceCritical) {
      return AttendanceStanding.critical;
    }
    if (value < kAttendanceLow) {
      return AttendanceStanding.low;
    }
    return AttendanceStanding.fine;
  }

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
      other.total == total &&
      other.fromPortal == fromPortal;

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
    fromPortal,
  );

  @override
  String toString() =>
      'CourseAttendance($label, $attended/$expected, $notMarked unmarked)';
}
