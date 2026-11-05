import 'package:meta/meta.dart';

import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../domain/timetable_data.dart';

/// One lesson, as the home screen widgets need it.
///
/// Two representations of the same two instants, deliberately:
///
/// * [startsAt] and [endsAt] as epoch milliseconds, which is what a countdown
///   needs — the native side subtracts them from its own clock, every minute,
///   long after Flutter has been killed.
/// * [startText] and [endText] as the app's own `08:00`, which is what gets
///   *drawn*. A widget that formatted the instant itself could disagree with
///   the screen behind it by an hour the first morning the clocks went back;
///   this way the words are always the app's and only the arithmetic is the
///   widget's.
@immutable
class WidgetLesson {
  const WidgetLesson({
    required this.startsAt,
    required this.endsAt,
    required this.startText,
    required this.endText,
    required this.subject,
    required this.dayLabel,
    required this.accent,
    this.code,
    this.room,
    this.teacher,
    this.kind,
  });

  /// Epoch milliseconds. For arithmetic only — never for display.
  final int startsAt;
  final int endsAt;

  /// `08:00`, already in the app's format.
  final String startText;
  final String endText;

  final String subject;

  /// `SS 201`, when the portal sent a code.
  final String? code;

  /// Already worded: `Room 204`, or the room's own name when it has one.
  final String? room;

  final String? teacher;

  /// `Lecture`, `Lab` — already translated.
  final String? kind;

  /// `Mon`, from the same `DateFormat.E` the day strip uses. The native side
  /// works out *today* and *tomorrow* from [startsAt] against its own
  /// calendar; this is for everything further out, where a weekday name is
  /// what a student actually wants to read.
  final String dayLabel;

  /// The subject's colour as a packed ARGB int — the same
  /// `UColor.forSubject` that draws the 3px bar on every lesson row, so a
  /// subject is the same colour on the home screen as it is in the app.
  final int accent;

  Map<String, Object?> toJson() => <String, Object?>{
    'start': startsAt,
    'end': endsAt,
    'startText': startText,
    'endText': endText,
    'subject': subject,
    if (code != null && code!.isNotEmpty) 'code': code,
    if (room != null && room!.isNotEmpty) 'room': room,
    if (teacher != null && teacher!.isNotEmpty) 'teacher': teacher,
    if (kind != null && kind!.isNotEmpty) 'kind': kind,
    'day': dayLabel,
    'accent': accent,
  };
}

/// Every word either widget can draw.
///
/// The native sides hold no English at all. They substitute a number for `%d`
/// and a time or a subject for `%s` and do nothing else, so a translated app
/// translates its widgets with it — and the one string a widget composes per
/// minute, the countdown, is still a string somebody wrote in `app_en.arb`.
///
/// Two compromises, both forced by where the arithmetic happens:
///
/// * `%d` rather than `{count}`, because `gen-l10n` resolves ICU placeholders
///   in Dart and would hand over a method rather than the template a widget
///   needs to fill in per minute.
/// * each plural as a pair, picked natively on `count == 1`. A language with
///   more plural forms than English would need more than a pair, which is the
///   honest limit of doing it this way.
///
/// Every word here is drawn by **both** native sides, and
/// `test/domain/widget_payload_test.dart` fails if one of them stops reading
/// one — a word nobody draws is dead weight on a home screen, and a word only
/// one platform draws is a widget that says less on an iPhone.
@immutable
class WidgetWords {
  const WidgetWords({
    required this.now,
    required this.next,
    required this.then,
    required this.today,
    required this.tomorrow,
    required this.minutesLeftOne,
    required this.minutesLeftMany,
    required this.minutesShort,
    required this.endingNow,
    required this.untilTime,
    required this.firstLessonOne,
    required this.firstLessonMany,
    required this.firstLessonAt,
    required this.breakOne,
    required this.breakMany,
    required this.nextUp,
    required this.doneForToday,
    required this.noLessonsToday,
    required this.nothingComing,
  });

  /// Eyebrows: the only uppercase text on either widget.
  final String now;
  final String next;
  final String then;
  final String today;
  final String tomorrow;

  /// `%d min left`, with `%d` the minutes. Said in full where there is a line
  /// for it — the lock screen, and the smallest layouts.
  final String minutesLeftOne;
  final String minutesLeftMany;

  /// `min`, under the number in the middle of the ring.
  ///
  /// The same string the app's own Today ring puts under its own number, so the
  /// two read identically: a figure, and the unit beneath it in a smaller,
  /// quieter size.
  final String minutesShort;

  /// The last minute of a lesson, where "0 min left" would be wrong and
  /// "1 min left" would be a lie.
  final String endingNow;

  /// `until %s`, with `%s` an end time the app has already formatted.
  final String untilTime;

  /// Nothing has started yet today: `First lesson in %d min`.
  final String firstLessonOne;
  final String firstLessonMany;

  /// The same, when the first lesson is more than an hour off and a count of
  /// minutes has stopped being the useful answer: `First lesson at %s`.
  final String firstLessonAt;

  /// Between two of today's lessons: `Break · %d min`.
  final String breakOne;
  final String breakMany;

  /// `Next: %s`, with `%s` a subject. Joined to a start time with ` · `, the
  /// same way every other secondary line on these widgets is built — one
  /// placeholder rather than two, so a translation can put the word anywhere
  /// without the widget having to know about word order.
  final String nextUp;

  /// Today had lessons and they are all over.
  final String doneForToday;

  /// Today had none at all: a weekend, or a holiday.
  final String noLessonsToday;

  /// Nothing in the whole window.
  final String nothingComing;

  Map<String, String> toJson() => <String, String>{
    'now': now,
    'next': next,
    'then': then,
    'today': today,
    'tomorrow': tomorrow,
    'minutesLeftOne': minutesLeftOne,
    'minutesLeftMany': minutesLeftMany,
    'minutesShort': minutesShort,
    'endingNow': endingNow,
    'untilTime': untilTime,
    'firstLessonOne': firstLessonOne,
    'firstLessonMany': firstLessonMany,
    'firstLessonAt': firstLessonAt,
    'breakOne': breakOne,
    'breakMany': breakMany,
    'nextUp': nextUp,
    'doneForToday': doneForToday,
    'noLessonsToday': noLessonsToday,
    'nothingComing': nothingComing,
  };
}

/// Everything the home screen widgets are given, in one payload.
///
/// It is a *schedule*, not a rendering. Which lesson is on, how many minutes
/// are left of it and what follows are all worked out natively, from the
/// device's own clock — because they have to be: the widget goes on drawing
/// for hours after the app that published this was killed, and a pre-worded
/// "23 min left" is wrong 60 seconds later.
///
/// What stays in Dart is every decision that needs the timetable rather than
/// the clock: which lessons exist, which were cancelled, how a room is worded,
/// what colour a subject is. So the widget still cannot disagree with the
/// screens about whether a class is happening — only about what time it is,
/// and about that the device is right and we are stale.
@immutable
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.lessons,
    required this.words,
    required this.generatedAt,
  });

  /// In the order they happen, **starting at midnight this morning** rather
  /// than at the moment this was published.
  ///
  /// The lessons that have already finished today are in here on purpose: the
  /// *Today's Lessons* widget draws the whole day and dims what is behind you,
  /// and a payload that dropped them would make the morning disappear off the
  /// home screen one lesson at a time. The *Current Lesson* widget ignores
  /// them, except to tell "nothing has started yet" from "the day is over" —
  /// which is the difference between its first state and its fourth.
  ///
  /// Cancelled lessons are not in here at all: a widget has no room to strike
  /// anything through, and "next" must never name a class that is off.
  final List<WidgetLesson> lessons;

  final WidgetWords words;

  /// When this was published, epoch milliseconds.
  ///
  /// Neither widget needs it to be correct — a payload too old to be useful is
  /// one whose days have all passed, and both sides work out the day they are
  /// drawing from their own clock — so this is here to answer "when did the
  /// app last manage this?" when a home screen looks wrong.
  /// `test/domain/widget_payload_test.dart` knows it is not read, and says so.
  final int generatedAt;

  bool get isEmpty => lessons.isEmpty;

  /// How far ahead a payload reaches. A week, matching the reminder window:
  /// far enough that a student who does not open the app all weekend still has
  /// a correct Monday morning on their home screen — and far enough that the
  /// empty states can name the *next school day*, which over a long holiday
  /// weekend is three days out.
  static const int horizonDays = 7;

  /// The shape the native sides parse. Bumped when a field changes meaning, so
  /// an old app and a new widget — which is what an upgrade is, for the few
  /// seconds before the app next runs — can tell.
  ///
  /// 3: the day's finished lessons are published too, and the words gained the
  /// five states the *Current Lesson* widget draws.
  /// 4: `min`, for the unit under the ring's number.
  static const int version = 4;

  Map<String, Object?> toJson() => <String, Object?>{
    'v': version,
    'generatedAt': generatedAt,
    'lessons': <Map<String, Object?>>[
      for (final WidgetLesson lesson in lessons) lesson.toJson(),
    ],
    'words': words.toJson(),
  };
}

/// Collects the lessons the widgets can reach, from midnight this morning on.
///
/// Starts at the top of [now]'s own day — not at [now] — so a widget can draw
/// the lessons already behind you as well as the ones ahead. Everything is
/// published in the order it happens; the native sides sort again anyway,
/// because a payload is not a promise.
///
/// [describeRoom], [kindOf], [dayLabel] and [accentOf] are passed in because
/// they are words and colours, and this file is domain-facing: the same reason
/// `buildWidgetData` took `describe` before it.
WidgetSnapshot buildWidgetSnapshot({
  required TimetableData data,
  required DateTime now,
  required WidgetWords words,
  required String? Function(ResolvedLesson lesson) describeRoom,
  required String? Function(ResolvedLesson lesson) kindOf,
  required String Function(DateTime date) dayLabel,
  required int Function(ResolvedLesson lesson) accentOf,
  int horizonDays = WidgetSnapshot.horizonDays,
}) {
  final DateTime today = Dates.only(now);
  final List<WidgetLesson> lessons = <WidgetLesson>[];

  for (int offset = 0; offset < horizonDays; offset++) {
    final DateTime date = Dates.addDays(today, offset);
    final ResolvedDay day = resolveDay(date: date, data: data);

    for (final ResolvedLesson lesson in day.lessons) {
      if (lesson.isCancelled) {
        continue;
      }
      lessons.add(
        WidgetLesson(
          startsAt: lesson.startsAt.millisecondsSinceEpoch,
          endsAt: lesson.endsAt.millisecondsSinceEpoch,
          startText: lesson.start.format(),
          endText: lesson.end.format(),
          subject: lesson.subject,
          code: lesson.courseCode,
          room: describeRoom(lesson),
          teacher: lesson.teacher,
          kind: kindOf(lesson),
          dayLabel: dayLabel(lesson.date),
          accent: accentOf(lesson),
        ),
      );
    }
  }

  return WidgetSnapshot(
    lessons: List<WidgetLesson>.unmodifiable(lessons),
    words: words,
    generatedAt: now.millisecondsSinceEpoch,
  );
}
