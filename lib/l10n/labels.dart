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
    LessonType.other => typeOther,
  };
}
