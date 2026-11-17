import 'package:meta/meta.dart';

import '../dates.dart';
import '../local_time.dart';
import 'attendance.dart';
import 'enums.dart';

/// One lesson on one date, as the portal published it.
///
/// The portal does not describe a week and leave the app to work out which
/// Tuesdays it falls on: it sends every lesson of the semester with its date
/// already decided, and the register attached. So this is the whole timetable,
/// and odd/even weeks, subgroups and admin overrides — the three things a day
/// used to be reconstructed from — are not part of it. There is nothing left to
/// resolve but "which of these is on this date", which is what makes
/// `resolveDay` shorter than it was rather than longer.
///
/// The last four fields are the exception: nothing in a portal reply says a
/// class was cancelled or moved, because the reply only ever describes how
/// things are *now*. They are filled in by comparing this sync against the one
/// before it — see `scheduleDiff` — which is the only way an app that is told
/// the truth twice can work out what changed in between.
@immutable
final class DatedLesson {
  const DatedLesson({
    required this.date,
    required this.start,
    required this.end,
    required this.subject,
    this.courseCode,
    this.type = LessonType.lecture,
    this.typeLabel,
    this.room,
    this.teacher,
    this.isShared = false,
    this.isRecitation = false,
    this.attendance,
    this.isCancelled = false,
    this.isNew = false,
    this.previousRoom,
    this.previousStart,
  });

  /// Date-only.
  final DateTime date;

  final LocalTime start;
  final LocalTime end;

  /// `Culturology` — the name on its own, with the code kept separately.
  final String subject;

  /// `SS 201`. Null when the portal sent only a name.
  final String? courseCode;

  final LessonType type;

  /// The portal's own short label — `Th`, `Pr`, `Lab`. Shown only when [type]
  /// came out as [LessonType.other], so a lesson kind Unify has never heard of
  /// still reads as something rather than as "Other".
  final String? typeLabel;

  final String? room;
  final String? teacher;

  /// A stream lesson (поток): several groups in the room together. The portal
  /// says only *that* it is shared, never with whom, so the app says the same.
  final bool isShared;

  /// On the timetable, but attending is not required.
  final bool isRecitation;

  /// The register, when the portal sent one. Null and
  /// [AttendanceStatus.notMarked] mean the same thing to a screen; the
  /// difference is only whether the field was in the payload at all.
  final AttendanceMark? attendance;

  /// It was in the last sync and is not in this one. Kept, and struck through,
  /// until the day is over: a class that quietly vanishes from a timetable is
  /// the one thing a student must not have to notice for themselves.
  final bool isCancelled;

  /// It is in this sync and was not in the last one.
  final bool isNew;

  /// Where it used to be, when this sync moved it.
  final String? previousRoom;
  final LocalTime? previousStart;

  AttendanceStatus get status =>
      attendance?.status ?? AttendanceStatus.notMarked;

  bool get hasMoved => previousRoom != null || previousStart != null;

  /// Anything a student would want told about: added, dropped or moved.
  bool get hasChanged => isCancelled || isNew || hasMoved;

  /// Identifies the same slot across two syncs — the date, the time and the
  /// subject, which is what makes "the same lesson" the same lesson. The room
  /// and the teacher are deliberately not in it: those are what changes.
  String get slotKey =>
      '${Dates.key(date)}|${start.format()}|${courseCode ?? subject}';

  Duration get duration => Duration(minutes: minutesBetween(start, end));

  DatedLesson copyWith({
    bool? isCancelled,
    bool? isNew,
    String? previousRoom,
    LocalTime? previousStart,
  }) => DatedLesson(
    date: date,
    start: start,
    end: end,
    subject: subject,
    courseCode: courseCode,
    type: type,
    typeLabel: typeLabel,
    room: room,
    teacher: teacher,
    isShared: isShared,
    isRecitation: isRecitation,
    attendance: attendance,
    isCancelled: isCancelled ?? this.isCancelled,
    isNew: isNew ?? this.isNew,
    previousRoom: previousRoom ?? this.previousRoom,
    previousStart: previousStart ?? this.previousStart,
  );

  /// The lesson as it goes into the record of a day that is over.
  ///
  /// Two things happen to it at once, and both happen only here, which is why
  /// this is one method and not two:
  ///
  /// * the register is replaced by whatever the portal now shows against it.
  ///   It is the one thing about a day that has already happened that is still
  ///   allowed to change, because a teacher fills it in that evening, or on
  ///   Friday for the whole week — so Tuesday's mark arrives days after
  ///   Tuesday.
  /// * the diff's annotations come off. "Added" and "204 → 311" are news, and
  ///   a class a student sat three weeks ago is simply a class they sat.
  ///
  /// Not [copyWith], which takes the value it is given or keeps the one it
  /// has: neither "no mark" nor "no longer new" can be said that way.
  DatedLesson recordedWith(AttendanceMark? mark) => DatedLesson(
    date: date,
    start: start,
    end: end,
    subject: subject,
    courseCode: courseCode,
    type: type,
    typeLabel: typeLabel,
    room: room,
    teacher: teacher,
    isShared: isShared,
    isRecitation: isRecitation,
    attendance: mark,
  );

  /// Everything a student can see about the lesson itself, ignoring what the
  /// diff has written on it. Used to decide whether a slot really changed.
  bool sameContentAs(DatedLesson other) =>
      subject == other.subject &&
      courseCode == other.courseCode &&
      type == other.type &&
      end == other.end &&
      room == other.room &&
      teacher == other.teacher &&
      isShared == other.isShared &&
      isRecitation == other.isRecitation;

  @override
  bool operator ==(Object other) =>
      other is DatedLesson &&
      other.date == date &&
      other.start == start &&
      other.end == end &&
      other.subject == subject &&
      other.courseCode == courseCode &&
      other.type == type &&
      other.typeLabel == typeLabel &&
      other.room == room &&
      other.teacher == teacher &&
      other.isShared == isShared &&
      other.isRecitation == isRecitation &&
      other.attendance == attendance &&
      other.isCancelled == isCancelled &&
      other.isNew == isNew &&
      other.previousRoom == previousRoom &&
      other.previousStart == previousStart;

  @override
  int get hashCode => Object.hashAll(<Object?>[
    date,
    start,
    end,
    subject,
    courseCode,
    type,
    typeLabel,
    room,
    teacher,
    isShared,
    isRecitation,
    attendance,
    isCancelled,
    isNew,
    previousRoom,
    previousStart,
  ]);

  @override
  String toString() =>
      'DatedLesson(${courseCode ?? ''} $subject, ${Dates.key(date)} '
      '${start.format()}–${end.format()}${isCancelled ? ' CANCELLED' : ''})';
}
