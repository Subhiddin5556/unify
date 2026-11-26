import '../../domain/models.dart';

/// A mark that has just appeared.
typedef NewMark = ({GradeCourse course, GradeNode node});

/// Which marks this phone has already told its owner about.
///
/// The portal cannot push anything, so the app finds out that a mark has
/// been given by comparing one fetch against the last. Without a record of
/// what has already been announced it would announce the same midterm on
/// every sync, for the rest of the semester.
///
/// The key is deliberately not the component's name. `Exam` appears both as
/// a top-level component and as a child of Midterm 1 in the same course, so
/// a name alone collides; and a mark that is *corrected* — 83 revised to 88 —
/// is news too, which is why the score is part of the key rather than just
/// the fact of being graded.
abstract final class MarkKey {
  static String of(GradeCourse course, GradeNode node, int index) =>
      '${course.code ?? course.title}|$index|${node.name}|${node.scorePct}';
}

/// Everything marked in [book] that [told] has not seen.
///
/// Pure, and deliberately so: deciding what is new is the part worth testing,
/// and it has nothing to do with notifications, storage or the clock.
///
/// Only top-level components are considered. A nested quiz landing would
/// otherwise fire twice — once for the quiz, once for the midterm whose
/// computed score moved — and the midterm is the one a student cares about.
List<NewMark> newMarksIn(GradeBook book, Set<String> told) {
  final GradeSemester? semester = book.current;
  if (semester == null) return const <NewMark>[];

  final List<NewMark> fresh = <NewMark>[];
  for (final GradeCourse course in semester.courses) {
    for (int i = 0; i < course.components.length; i++) {
      final GradeNode node = course.components[i];
      if (!node.isGraded) continue;
      if (told.contains(MarkKey.of(course, node, i))) continue;
      fresh.add((course: course, node: node));
    }
  }
  return List<NewMark>.unmodifiable(fresh);
}

/// Every key in [book], whether or not it has been announced.
///
/// Used to write the record forward after announcing, and to prime it on a
/// first run so that installing the app does not deliver one notification
/// per mark already on the portal.
Set<String> allMarkKeys(GradeBook book) {
  final GradeSemester? semester = book.current;
  if (semester == null) return <String>{};

  return <String>{
    for (final GradeCourse course in semester.courses)
      for (int i = 0; i < course.components.length; i++)
        if (course.components[i].isGraded)
          MarkKey.of(course, course.components[i], i),
  };
}
