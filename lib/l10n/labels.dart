import '../domain/academic_period.dart';
import '../domain/models/enums.dart';
import 'app_localizations.dart';

/// Translations for the domain's enums.
///
/// The domain stays free of Flutter and of localisation, so the mapping from a
/// [LessonType] to the words a student reads lives here.
extension UnifyLabels on L {
  String lessonType(LessonType type) => switch (type) {
    LessonType.lecture => typeLecture,
    LessonType.seminar => typeSeminar,
    LessonType.lab => typeLab,
    LessonType.practice => typePractice,
    LessonType.exam => typeExam,
    LessonType.other => typeOther,
  };

  /// What kind of week it is. The exam sessions are read out of the timetable
  /// rather than out of a calendar someone typed in, so they have no name of
  /// their own and this is the whole of what there is to say about one.
  String periodKind(PeriodKind kind) => switch (kind) {
    PeriodKind.orientation => periodKindOrientation,
    PeriodKind.teaching => periodKindTeaching,
    PeriodKind.midterm => periodKindMidterm,
    PeriodKind.exams => periodKindExams,
    PeriodKind.review => periodKindReview,
    PeriodKind.breakTime => periodKindBreak,
  };
}
