import 'academic_period.dart';
import 'dates.dart';
import 'models/dated_lesson.dart';

/// How far apart two exams can be and still count as the same session.
///
/// Three days: a Monday and a Thursday exam are plainly the same exam week, a
/// fortnight apart is two different things.
const int kExamSessionGapDays = 3;

/// The exam sessions in a semester, worked out from the timetable itself.
///
/// The university publishes its year as a table of coloured weeks — teaching,
/// midterms, exams, the break — and the app used to be given that table by an
/// admin. The portal does not publish it. What the portal does publish is every
/// exam, on its date, in the same list as every lesson, so the sessions can be
/// read back out of it: a run of exams with no long gap in it is a session.
///
/// This is what lets Week still say "EXAM WEEK" at the top of December, and
/// Today still say "Exams start in nine days" — from the student's own
/// timetable rather than from a calendar someone had to type in.
List<AcademicPeriod> examPeriods(List<DatedLesson> lessons) {
  final List<DatedLesson> exams =
      <DatedLesson>[
        for (final DatedLesson lesson in lessons)
          if (lesson.type.isAssessment && !lesson.isCancelled) lesson,
      ]..sort(
        (DatedLesson a, DatedLesson b) => a.date.compareTo(b.date),
      );
  if (exams.isEmpty) {
    return const <AcademicPeriod>[];
  }

  final List<AcademicPeriod> periods = <AcademicPeriod>[];
  DateTime start = exams.first.date;
  DateTime end = exams.first.date;
  bool midterm = _isMidterm(exams.first);

  void close() {
    periods.add(
      AcademicPeriod(
        id: 'exams-${Dates.key(start)}',
        kind: midterm ? PeriodKind.midterm : PeriodKind.exams,
        // Named by its kind on screen. The portal has no name for a session,
        // and "Exam session 2" would be the app making one up.
        name: '',
        startDate: start,
        endDate: end,
      ),
    );
  }

  for (final DatedLesson exam in exams.skip(1)) {
    if (Dates.between(end, exam.date) > kExamSessionGapDays) {
      close();
      start = exam.date;
      midterm = _isMidterm(exam);
    } else {
      midterm = midterm && _isMidterm(exam);
    }
    end = exam.date;
  }
  close();

  return List<AcademicPeriod>.unmodifiable(periods);
}

/// A midterm says so in the label the portal sends; everything else that is an
/// exam is the end-of-semester session.
bool _isMidterm(DatedLesson exam) {
  final String text = '${exam.typeLabel ?? ''} ${exam.subject}'.toLowerCase();
  return text.contains('mid') || text.contains('промеж');
}
