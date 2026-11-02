import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/reminder_planner.dart';
import 'package:unify/l10n/app_localizations.dart';
import 'package:unify/services/notifications/reminder_wording.dart';

import '../support/sample_lessons.dart';

/// What a reminder says on a lock screen.
///
/// A student reads this once, for about four seconds, with the phone in one
/// hand and a coat in the other, and then acts on it — so the ordering of what
/// it says is not a style question. These tests are about the order.
void main() {
  late L l10n;

  setUpAll(() async {
    l10n = await L.delegate.load(const Locale('en'));
  });

  ResolvedLesson lesson({
    bool isRecitation = false,
    String? room = '404 CS 2',
  }) => SampleLessons.lesson(
    date: DateTime(2026, 10, 5),
    subject: 'Calculus',
    code: 'MATH 101',
    start: const LocalTime(8, 30),
    end: const LocalTime(9, 20),
    room: room,
    isRecitation: isRecitation,
  );

  PlannedReminder before(ResolvedLesson of, {int minutes = 10}) =>
      PlannedReminder(
        id: 1,
        kind: ReminderKind.beforeClass,
        at: of.startsAt.subtract(Duration(minutes: minutes)),
        forDate: of.date,
        lesson: of,
      );

  group('a recitation', () {
    test('says it is not required, before it says where', () {
      final String body = ReminderWording.body(
        before(lesson(isRecitation: true)),
        l10n,
      );

      // The sentence first, the room after it. Collapsed to one line on a lock
      // screen the room is what gets cut, and the room is the half a student
      // can afford to lose: they are deciding whether to set off at all.
      expect(body, startsWith('A recitation'));
      expect(body, contains('not required'));
      expect(body, endsWith('404 CS 2'));
    });

    test('still names the subject and the countdown in the title', () {
      // Whatever the body says, the title answers "which class, how long" —
      // that is what makes a reminder recognisable at a glance in a stack of
      // them.
      final String title = ReminderWording.title(
        before(lesson(isRecitation: true)),
        l10n,
      );
      expect(title, contains('Calculus'));
      expect(title, contains('10'));
    });

    test('with no room is the sentence alone, and no dangling comma', () {
      final String body = ReminderWording.body(
        before(lesson(isRecitation: true, room: null)),
        l10n,
      );
      expect(body, l10n.notifyOptional);
      expect(body, isNot(endsWith(',')));
    });

    test('a room of nothing but spaces is no room at all', () {
      // The portal does send an empty-ish room. `", "` on the end of a
      // notification is the sort of thing nobody notices until it ships.
      final String body = ReminderWording.body(
        before(lesson(isRecitation: true, room: '   ')),
        l10n,
      );
      expect(body, l10n.notifyOptional);
    });
  });

  group('a class that counts', () {
    test('says only where it is', () {
      // The point of the whole change: "attendance is not required" must never
      // appear on a lesson the register is counting.
      final String body = ReminderWording.body(before(lesson()), l10n);
      expect(body, '404 CS 2');
      expect(body, isNot(contains('not required')));
    });

    test('a bare number gets the word Room, a named one keeps its own', () {
      // "Room 404 CS 2" is not what is written on the door.
      expect(
        ReminderWording.body(before(lesson(room: '204')), l10n),
        'Room 204',
      );
      expect(
        ReminderWording.body(before(lesson(room: 'Lab 3')), l10n),
        'Lab 3',
      );
    });

    test('and with no room at all, says nothing rather than a comma', () {
      expect(ReminderWording.body(before(lesson(room: null)), l10n), '');
    });
  });

  group('the evening summary', () {
    PlannedReminder summary(ResolvedLesson first) => PlannedReminder(
      id: 2,
      kind: ReminderKind.dailySummary,
      at: DateTime(2026, 10, 4, 20),
      forDate: DateTime(2026, 10, 5),
      classCount: 3,
      firstLesson: first,
    );

    test('counts the day and names the first class of it', () {
      final String body = ReminderWording.body(
        summary(lesson(room: '204')),
        l10n,
      );
      expect(body, contains('08:30'));
      expect(body, contains('Calculus'));
      expect(body, contains('Room 204'));
    });

    test('does not mention a recitation, deliberately', () {
      // Scope, pinned so that changing it is a decision rather than a drift.
      // Tonight's question is "when do I start tomorrow"; whether one of the
      // day's classes is optional is a question for the reminder that fires
      // ten minutes before that class, where it can be acted on.
      final String body = ReminderWording.body(
        summary(lesson(isRecitation: true, room: '204')),
        l10n,
      );
      expect(body, isNot(contains('not required')));
    });

    test('a first class with no room leaves no dangling comma', () {
      final String body = ReminderWording.body(
        summary(lesson(room: null)),
        l10n,
      );
      expect(body, isNot(contains(', ')));
      expect(body, endsWith('Calculus'));
    });
  });
}
