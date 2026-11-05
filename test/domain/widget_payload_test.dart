import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/services/widget/widget_data.dart';

/// The payload, checked against the two files that read it.
///
/// `buildWidgetSnapshot` writes JSON; `android/.../UnifyWidgetData.kt` and
/// `ios/UnifyWidget/UnifySchedule.swift` read it. Nothing makes those three
/// agree — not the analyser, not a Flutter test, not even a build, because
/// each native side answers a missing key with an empty string and draws a
/// widget with a blank line in it. The first thing anybody would notice is a
/// home screen with no room on it.
///
/// So the keys are read back out of the Kotlin and the Swift, as text, and
/// compared with what Dart actually publishes. Rename a field in one place and
/// this fails naming the other two.
void main() {
  late Map<String, Object?> payload;
  late Map<String, Object?> lesson;
  late Map<String, Object?> words;

  setUpAll(() {
    payload = _samplePayload();
    lesson =
        (payload['lessons']! as List<Object?>).first! as Map<String, Object?>;
    words = payload['words']! as Map<String, Object?>;
  });

  /// `v` and `generatedAt` are published for whoever is reading a payload by
  /// hand, not for the widgets: both sides work out staleness from the lessons
  /// themselves. Everything else has to be drawn by both of them.
  const Set<String> notForDrawing = <String>{'v', 'generatedAt'};

  group('Kotlin', () {
    late Set<String> keys;

    setUpAll(() {
      keys = _jsonKeysIn(
        File(
          'android/app/src/main/kotlin/com/application/unify/widget/UnifyWidgetData.kt',
        ),
        // optString("day"), optLong("start", …), optStringOrNull("room"),
        // optJSONArray("lessons"), optJSONObject("words").
        RegExp(r'opt[A-Za-z]+\(\s*"([A-Za-z]+)"'),
      );
    });

    test('reads nothing Dart does not publish', () {
      final Set<String> published = <String>{
        ...payload.keys,
        ...lesson.keys,
        ...words.keys,
      };
      expect(
        keys.difference(published),
        isEmpty,
        reason:
            'the Android widget reads a key the payload has not had since '
            'somebody renamed it',
      );
    });

    test('reads everything Dart publishes for it', () {
      final Set<String> published = <String>{
        ...payload.keys,
        ...lesson.keys,
        ...words.keys,
      }..removeAll(notForDrawing);
      expect(
        published.difference(keys),
        isEmpty,
        reason: 'the payload carries a field the Android widget never draws',
      );
    });
  });

  group('Swift', () {
    late Set<String> keys;

    setUpAll(() {
      keys = _swiftPayloadKeys(File('ios/UnifyWidget/UnifySchedule.swift'));
    });

    test('decodes nothing Dart does not publish', () {
      final Set<String> published = <String>{
        ...payload.keys,
        ...lesson.keys,
        ...words.keys,
      };
      expect(
        keys.difference(published),
        isEmpty,
        reason: 'the iOS widget decodes a key the payload does not carry',
      );
    });

    test('decodes everything Dart publishes for it', () {
      final Set<String> published = <String>{
        ...payload.keys,
        ...lesson.keys,
        ...words.keys,
      }..removeAll(notForDrawing);
      expect(
        published.difference(keys),
        isEmpty,
        reason: 'the payload carries a field the iOS widget never draws',
      );
    });
  });

  test('both sides are given the same %d and %s to fill in', () {
    // The countdown is the one string composed natively, twice, and a
    // placeholder that only one of them substitutes is a widget that reads
    // "%d min left" on one platform.
    for (final String key in <String>[
      'minutesLeftMany',
      'firstLessonMany',
      'breakMany',
    ]) {
      expect(words[key], contains('%d'), reason: '$key counts minutes');
    }
    for (final String key in <String>['untilTime', 'firstLessonAt', 'nextUp']) {
      expect(words[key], contains('%s'), reason: '$key takes a word from Dart');
    }
    // The singular forms take no number: that is the whole point of the pair.
    for (final String key in <String>[
      'minutesLeftOne',
      'firstLessonOne',
      'breakOne',
    ]) {
      expect(words[key], isNot(contains('%d')), reason: '$key is the singular');
    }

    for (final File file in <File>[
      File(
        'android/app/src/main/kotlin/com/application/unify/widget/UnifyWidgetData.kt',
      ),
      File('ios/UnifyWidget/UnifySchedule.swift'),
    ]) {
      final String source = file.readAsStringSync();
      expect(
        source,
        contains('"%d"'),
        reason: '${file.path} never substitutes the minute count',
      );
      expect(
        source,
        contains('"%s"'),
        reason: '${file.path} never substitutes the end time',
      );
    }
  });
}

/// A payload with every optional field filled in, so the key sets are complete.
Map<String, Object?> _samplePayload() {
  final DateTime now = DateTime(2026, 10, 5, 8, 30);
  final WidgetSnapshot snapshot = buildWidgetSnapshot(
    data: TimetableData(
      semester: Semester(
        id: 's1',
        name: 'Autumn',
        startDate: DateTime(2026, 9),
        endDate: DateTime(2026, 12, 20),
      ),
      dated: <DatedLesson>[
        DatedLesson(
          date: DateTime(2026, 10, 5),
          start: const LocalTime(8, 0),
          end: const LocalTime(9, 20),
          subject: 'Linear Algebra',
          courseCode: 'MATH 201',
          room: '204',
          teacher: 'A. Karimov',
          type: LessonType.lab,
        ),
      ],
    ),
    now: now,
    words: const WidgetWords(
      now: 'Now',
      next: 'Next',
      then: 'Then',
      today: 'Today',
      tomorrow: 'Tomorrow',
      minutesLeftOne: '1 min left',
      minutesLeftMany: '%d min left',
      minutesShort: 'min',
      endingNow: 'Ending now',
      untilTime: 'until %s',
      firstLessonOne: 'First lesson in 1 min',
      firstLessonMany: 'First lesson in %d min',
      firstLessonAt: 'First lesson at %s',
      breakOne: 'Break \u00b7 1 min',
      breakMany: 'Break \u00b7 %d min',
      nextUp: 'Next: %s',
      doneForToday: 'Done for today',
      noLessonsToday: 'No lessons today',
      nothingComing: 'Nothing coming up',
    ),
    describeRoom: (ResolvedLesson lesson) => 'Room ${lesson.room}',
    kindOf: (ResolvedLesson lesson) => 'Lab',
    dayLabel: (DateTime date) => 'Mon',
    accentOf: (ResolvedLesson lesson) => 0xFFFFB547,
  );

  expect(
    snapshot.lessons,
    hasLength(1),
    reason: 'the sample has to publish one lesson for its keys to be read',
  );
  return jsonDecode(jsonEncode(snapshot.toJson())) as Map<String, Object?>;
}

/// Every JSON key a source file asks for, by [pattern].
Set<String> _jsonKeysIn(File file, RegExp pattern) {
  expect(file.existsSync(), isTrue, reason: '${file.path} is missing');
  return <String>{
    for (final RegExpMatch match in pattern.allMatches(file.readAsStringSync()))
      match.group(1)!,
  };
}

/// The keys Swift decodes: the stored properties of the `*Payload` structs,
/// which `Decodable` turns into coding keys of the same name.
Set<String> _swiftPayloadKeys(File file) {
  expect(file.existsSync(), isTrue, reason: '${file.path} is missing');
  final String source = file.readAsStringSync();
  final Set<String> keys = <String>{};

  for (final RegExpMatch struct in RegExp(
    r'struct (\w*Payload): Decodable \{',
  ).allMatches(source)) {
    final int start = struct.end;
    // The properties come first; the computed `var` that maps them into the
    // widget's own types ends the list.
    final int end = source.indexOf('var ', start);
    final String body = source.substring(
      start,
      end == -1 ? source.length : end,
    );
    for (final RegExpMatch property in RegExp(
      r'^\s*let (\w+):',
      multiLine: true,
    ).allMatches(body)) {
      keys.add(property.group(1)!);
    }
  }

  expect(keys, isNotEmpty, reason: 'no Decodable payload structs found');
  return keys;
}
