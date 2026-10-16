import '../../domain/dates.dart';
import '../../domain/exam_periods.dart';
import '../../domain/models.dart';
import '../../domain/schedule_diff.dart';
import '../../domain/timetable_data.dart';
import '../repository.dart';
import 'demo_portal.dart';

/// The app with no portal behind it.
///
/// Readme §9: Unify has to run fully with no backend at all — for a demo, for
/// the design gallery, and for anyone outside the university network, which is
/// most of the world. Demo mode takes any username and any password, because
/// there is nothing here to protect.
///
/// It is not a stub: it generates a real semester around today, with the
/// register filled in, marks half-published, an exam week a few weeks out, and
/// a cancelled class and a moved room in the next two days — so every state
/// the screens can show is reachable without a network.
class DemoRepository implements UnifyRepository {
  DemoRepository({DateTime Function()? now, bool signedIn = false})
    : _now = now ?? DateTime.now,
      _student = signedIn ? DemoPortal.student : null;

  final DateTime Function() _now;

  StudentProfile? _student;
  DateTime? _syncedAt;

  @override
  DateTime? get lastSyncedAt => _syncedAt;

  /// There is nothing to be offline from.
  @override
  bool get isOffline => false;

  @override
  Future<StudentProfile?> signedIn() async => _student;

  @override
  Future<SignInResult> signIn({
    required String username,
    required String password,
    required bool staySignedIn,
  }) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return const SignInRejected();
    }
    _student = DemoPortal.student;
    return const SignedIn(DemoPortal.student);
  }

  @override
  Future<StudentSnapshot?> cached() async =>
      _student == null ? null : _snapshot();

  @override
  Future<SyncOutcome> sync() async {
    if (_student == null) {
      return const SyncSignedOut();
    }
    _syncedAt = _now();
    return Synced(_snapshot());
  }

  @override
  Future<void> signOut() async {
    _student = null;
    _syncedAt = null;
  }

  StudentSnapshot _snapshot() {
    final DateTime at = _now();
    final List<DatedLesson> lessons = _withChanges(
      DemoPortal.lessons(at),
      at,
    );

    return StudentSnapshot(
      student: DemoPortal.student,
      syncedAt: _syncedAt ?? at,
      data: TimetableData(
        semester: DemoPortal.semester(at),
        dated: lessons,
        periods: examPeriods(lessons),
        attendance: summariseAttendance(lessons),
        grades: DemoPortal.grades(at),
      ),
      changes: _changes(lessons, at),
    );
  }

  /// One class dropped and one room moved in the next two days.
  ///
  /// A demo where nothing has ever changed cannot show the thing the app is
  /// for, so these are planted rather than waited for. They are the same two
  /// every launch, which is what makes a demo worth walking someone through.
  List<DatedLesson> _withChanges(List<DatedLesson> lessons, DateTime at) {
    final DateTime today = Dates.only(at);
    final DateTime tomorrow = Dates.addDays(today, 1);

    DatedLesson? dropped = _firstOn(lessons, tomorrow);
    final DatedLesson? moved = _secondOn(lessons, today);
    // Late on a Friday there is no tomorrow with lessons on it; the demo then
    // simply has one change instead of two rather than inventing a Sunday.
    dropped ??= _firstOn(lessons, Dates.addDays(today, 2));

    return List<DatedLesson>.unmodifiable(<DatedLesson>[
      for (final DatedLesson lesson in lessons)
        if (lesson == dropped)
          lesson.copyWith(isCancelled: true)
        else if (lesson == moved)
          lesson.copyWith(previousRoom: lesson.room == '204' ? '311' : '204')
        else
          lesson,
    ]);
  }

  List<ScheduleChange> _changes(List<DatedLesson> lessons, DateTime at) =>
      List<ScheduleChange>.unmodifiable(<ScheduleChange>[
        for (final DatedLesson lesson in lessons)
          if (!lesson.date.isBefore(Dates.only(at)) && lesson.hasChanged)
            ScheduleChange(
              kind: lesson.isCancelled
                  ? ScheduleChangeKind.removed
                  : ScheduleChangeKind.moved,
              lesson: lesson,
            ),
      ]);

  DatedLesson? _firstOn(List<DatedLesson> lessons, DateTime date) {
    for (final DatedLesson lesson in lessons) {
      if (Dates.sameDay(lesson.date, date)) {
        return lesson;
      }
    }
    return null;
  }

  DatedLesson? _secondOn(List<DatedLesson> lessons, DateTime date) {
    bool seenOne = false;
    for (final DatedLesson lesson in lessons) {
      if (!Dates.sameDay(lesson.date, date)) {
        continue;
      }
      if (seenOne) {
        return lesson;
      }
      seenOne = true;
    }
    return null;
  }
}
