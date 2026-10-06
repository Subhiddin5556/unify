import 'package:meta/meta.dart';

import 'dates.dart';
import 'local_time.dart';
import 'models/course.dart';
import 'models/resolved_day.dart';
import 'resolve_day.dart';
import 'timetable_data.dart';

/// One lesson that matched a search, on the next date it actually happens.
@immutable
final class SearchHit {
  const SearchHit({required this.date, required this.lesson});

  /// Date-only. The soonest date from the search's starting point on which
  /// this lesson occurs.
  final DateTime date;

  /// Resolved for [date], so a cancelled class says so and a moved room shows
  /// the new one rather than the weekly value.
  final ResolvedLesson lesson;

  @override
  bool operator ==(Object other) =>
      other is SearchHit && other.date == date && other.lesson == lesson;

  @override
  int get hashCode => Object.hash(date, lesson);
}

/// How far ahead a search looks.
///
/// A weekly timetable repeats every week, and an odd/even one every two, so
/// four weeks finds every recurring lesson even when a holiday displaces one —
/// while keeping the answer to "when is my next X" a date rather than a list of
/// every remaining occurrence until June.
const int kSearchLookaheadDays = 28;

/// Lessons matching [query] in the four weeks from [from], soonest first.
///
/// This is deliberately thin: it resolves each day in the window with
/// [resolveDay] — the one resolver — and searches what comes back, rather than
/// matching the weekly grid and working out dates itself. So odd/even weeks,
/// subgroups, holidays, semester bounds, cancellations, room changes and
/// one-off extra classes are all already applied, and search can never disagree
/// with what the day screens show.
///
/// Every whitespace-separated term has to match something: "soc 407" finds
/// Sociology in room 407 and not every lesson in that room. Terms match
/// anywhere in the subject, teacher, room or building — "pira" finds Pirakova,
/// because nobody types a full name into a search field.
///
/// One row per lesson, not per occurrence: a class every Thursday would
/// otherwise fill the results with fifteen identical rows. The earliest date
/// wins, and that is the one the result jumps to.
List<SearchHit> searchTimetable({
  required Course course,
  required int subgroup,
  required TimetableData data,
  required String query,
  required DateTime from,
  int lookaheadDays = kSearchLookaheadDays,
  int limit = 40,
}) {
  final List<String> terms = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((String term) => term.isNotEmpty)
      .toList();
  if (terms.isEmpty) {
    return const <SearchHit>[];
  }

  final DateTime start = Dates.only(from);
  final LocalTime clock = LocalTime.from(from);
  final List<SearchHit> hits = <SearchHit>[];
  final Set<String> seen = <String>{};

  for (int i = 0; i < lookaheadDays; i++) {
    final DateTime date = Dates.addDays(start, i);
    final ResolvedDay day = resolveDay(
      course: course,
      subgroup: subgroup,
      date: date,
      data: data,
    );

    for (final ResolvedLesson lesson in day.lessons) {
      // The weekly lesson it came from, so the same Thursday class on four
      // different Thursdays counts once. An extra class added for one date has
      // no weekly lesson, and is its own row.
      // "When is my next Sociology" must not answer with this morning's,
      // which is what searching from midnight today would do. Only the first
      // day needs this; every later one is wholly ahead.
      if (i == 0 && lesson.end.compareTo(clock) < 0) {
        continue;
      }
      final String identity = lesson.source?.id ?? lesson.key;
      if (!seen.add(identity)) {
        continue;
      }
      if (_matches(lesson, terms)) {
        hits.add(SearchHit(date: date, lesson: lesson));
      }
    }
  }

  // Already in date order from the loop; sort by time within a date so a
  // morning lesson is listed above an afternoon one.
  hits.sort((SearchHit a, SearchHit b) {
    final int byDate = a.date.compareTo(b.date);
    if (byDate != 0) {
      return byDate;
    }
    return a.lesson.start.compareTo(b.lesson.start);
  });

  return hits.length > limit ? hits.sublist(0, limit) : hits;
}

bool _matches(ResolvedLesson lesson, List<String> terms) {
  final String haystack = <String>[
    lesson.subject,
    lesson.teacher ?? '',
    lesson.room ?? '',
    lesson.building ?? '',
  ].join(' ').toLowerCase();

  for (final String term in terms) {
    if (!haystack.contains(term)) {
      return false;
    }
  }
  return true;
}
