import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/local_time.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/recitation.dart';

/// A recitation is on the timetable but is not compulsory.
///
/// Asked from the phone: "for recit class did you add a notification that this
/// class is not mandatory?". It was not marked at all — the university's grid
/// tags it, and the importer carries the tag into the lesson's notes, so the
/// fact was on screen only as the word "Recitation" buried in a notes line.
ResolvedLesson lessonWith(String? notes) => ResolvedLesson(
  key: 'k',
  date: DateTime(2026, 10, 5),
  start: const LocalTime(9, 30),
  end: const LocalTime(10, 20),
  subject: 'Sociology',
  type: LessonType.lecture,
  notes: notes,
);

void main() {
  test('the importer\'s tag is recognised, wherever it sits in the line', () {
    expect(isRecitationNote('SS 110 · Recitation · With BA, DIGEC'), isTrue);
    expect(isRecitationNote('Recitation'), isTrue);
    // The grid is typed by hand, so case is not something to rely on.
    expect(isRecitationNote('ss 110 · recitation'), isTrue);
  });

  test('an ordinary lesson is not one', () {
    expect(isRecitationNote(null), isFalse);
    expect(isRecitationNote(''), isFalse);
    expect(isRecitationNote('SS 110 · With BA, DIGEC'), isFalse);
  });

  test('a resolved lesson carries the flag', () {
    expect(lessonWith('SS 101 · Recitation').isRecitation, isTrue);
    expect(lessonWith('SS 101').isRecitation, isFalse);
  });
}
