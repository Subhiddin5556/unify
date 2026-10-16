import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/academic_period.dart';
import 'package:unify/domain/exam_periods.dart';
import 'package:unify/domain/models.dart';

DatedLesson lesson(
  String date, {
  LessonType type = LessonType.lecture,
  String subject = 'Data Structures',
  String? label,
}) => DatedLesson(
  date: DateTime.parse(date),
  start: const LocalTime(9, 0),
  end: const LocalTime(11, 0),
  subject: subject,
  courseCode: 'CS 201',
  type: type,
  typeLabel: label,
);

void main() {
  test('a semester with no exams has no sessions', () {
    expect(
      examPeriods(<DatedLesson>[lesson('2026-10-05'), lesson('2026-10-06')]),
      isEmpty,
    );
  });

  test('a run of exams is one session', () {
    final List<AcademicPeriod> periods = examPeriods(<DatedLesson>[
      lesson('2026-12-14', type: LessonType.exam),
      lesson('2026-12-16', type: LessonType.exam, subject: 'Genetics'),
      lesson('2026-12-18', type: LessonType.exam, subject: 'Culturology'),
    ]);
    expect(periods, hasLength(1));
    expect(periods.single.kind, PeriodKind.exams);
    expect(periods.single.startDate, DateTime(2026, 12, 14));
    expect(periods.single.endDate, DateTime(2026, 12, 18));
  });

  test('a fortnight apart is two sessions, not one long one', () {
    final List<AcademicPeriod> periods = examPeriods(<DatedLesson>[
      lesson('2026-10-19', type: LessonType.exam, label: 'Midterm'),
      lesson('2026-12-14', type: LessonType.exam),
    ]);
    expect(periods, hasLength(2));
    // The one the portal called a midterm says so.
    expect(periods.first.kind, PeriodKind.midterm);
    expect(periods.last.kind, PeriodKind.exams);
  });

  test('a dropped exam does not hold a session open', () {
    final List<AcademicPeriod> periods = examPeriods(<DatedLesson>[
      lesson('2026-12-14', type: LessonType.exam),
      DatedLesson(
        date: DateTime(2026, 12, 18),
        start: const LocalTime(9, 0),
        end: const LocalTime(11, 0),
        subject: 'Genetics',
        type: LessonType.exam,
        isCancelled: true,
      ),
    ]);
    expect(periods.single.endDate, DateTime(2026, 12, 14));
  });

  test('a session has a stable id, so a rebuild does not duplicate it', () {
    final List<DatedLesson> exams = <DatedLesson>[
      lesson('2026-12-14', type: LessonType.exam),
    ];
    expect(examPeriods(exams).single.id, examPeriods(exams).single.id);
  });
}
