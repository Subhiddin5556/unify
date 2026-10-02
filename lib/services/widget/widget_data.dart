import 'package:meta/meta.dart';

import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../domain/timetable_data.dart';

/// What the home screen widget is showing.
@immutable
class WidgetEntry {
  const WidgetEntry({
    required this.subject,
    required this.detail,
    this.isNow = false,
    this.isTomorrow = false,
  });

  final String subject;

  /// "Room 204 · 10:30", already assembled.
  final String detail;

  /// Amber NOW rather than blue NEXT.
  final bool isNow;

  /// Shown once today is over.
  final bool isTomorrow;
}

/// Everything the widget needs, in the shape it draws.
///
/// Readme §6.4: the small widget shows one lesson, the medium one shows up to
/// three — or tomorrow's first once today is done. Working that out here, in
/// Dart, from [resolveDay] means the widget can never disagree with the app:
/// Kotlin only draws what it is handed.
@immutable
class WidgetData {
  const WidgetData({this.entries = const <WidgetEntry>[], this.emptyMessage});

  /// In the order they happen. Empty when there is nothing to show.
  final List<WidgetEntry> entries;

  /// What to say when [entries] is empty.
  final String? emptyMessage;

  bool get isEmpty => entries.isEmpty;

  /// How many entries the medium widget shows.
  static const int maxEntries = 3;
}

/// Builds the widget's contents for a moment in time.
///
/// [roomLabel] and [emptyMessage] are passed in rather than built here, because
/// the words belong in the ARB files and this is plain domain-facing code.
WidgetData buildWidgetData({
  required Course course,
  required int subgroup,
  required TimetableData data,
  required DateTime now,
  required String Function(ResolvedLesson lesson) describe,
  required String emptyMessage,
}) {
  final DateTime today = Dates.only(now);
  final ResolvedDay day = resolveDay(
    course: course,
    subgroup: subgroup,
    date: today,
    data: data,
  );

  final ResolvedLesson? current = day.currentAt(now);
  final List<ResolvedLesson> upcoming = day.lessons
      .where(
        (ResolvedLesson lesson) =>
            !lesson.isCancelled && lesson.isUpcoming(now),
      )
      .toList(growable: false);

  final List<WidgetEntry> entries = <WidgetEntry>[
    if (current != null)
      WidgetEntry(
        subject: current.subject,
        detail: describe(current),
        isNow: true,
      ),
    for (final ResolvedLesson lesson in upcoming)
      WidgetEntry(subject: lesson.subject, detail: describe(lesson)),
  ];

  if (entries.isNotEmpty) {
    return WidgetData(
      entries: entries.take(WidgetData.maxEntries).toList(growable: false),
    );
  }

  // Today is done. Readme §6.4: show tomorrow's first lesson instead of an
  // empty box — the widget's whole job is to answer "what's next".
  final ResolvedDay tomorrow = resolveDay(
    course: course,
    subgroup: subgroup,
    date: Dates.addDays(today, 1),
    data: data,
  );
  final ResolvedLesson? first = tomorrow.firstActive;

  if (first == null) {
    return WidgetData(emptyMessage: emptyMessage);
  }
  return WidgetData(
    entries: <WidgetEntry>[
      WidgetEntry(
        subject: first.subject,
        detail: describe(first),
        isTomorrow: true,
      ),
    ],
  );
}
