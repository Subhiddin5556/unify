import 'package:flutter/widgets.dart';

import '../../design/components/clock.dart';
import '../../design/components/lesson_row.dart';
import '../../design/motion.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';

/// The day's lessons, in order, with the breaks between them and a thin amber
/// line showing where "now" is.
///
/// Shared by Today and Week so a student is never shown two different versions
/// of the same day.
class UDayTimeline extends StatelessWidget {
  const UDayTimeline({
    super.key,
    required this.day,
    required this.now,
    this.onTapLesson,
    this.showNowLine = true,
    this.animateEntry = true,
  });

  final ResolvedDay day;

  /// Where "now" comes from.
  final NowFn now;

  final ValueChanged<ResolvedLesson>? onTapLesson;

  /// Week shows other days too, where a "now" line would be meaningless.
  final bool showNowLine;

  final bool animateEntry;

  /// A break shorter than this is not worth mentioning.
  static const int _minBreakMinutes = 10;

  @override
  Widget build(BuildContext context) {
    if (day.lessons.isEmpty) {
      return const SizedBox.shrink();
    }
    // The line creeps rather than races, so a minute is plenty — and it keeps
    // the per-second work inside the hero's ring where it belongs.
    return UClock(
      interval: const Duration(minutes: 1),
      now: now,
      builder: (BuildContext context, DateTime at) => _build(context, at),
    );
  }

  Widget _build(BuildContext context, DateTime at) {
    final List<Widget> rows = <Widget>[];
    final bool isToday = _sameDay(day.date, at);

    // The line sits on the boundary before the first lesson that hasn't
    // finished, so everything above it is done.
    //
    // It is deliberately *not* drawn proportionally through a running lesson:
    // at any mid-lesson moment that lands on top of the subject and strikes it
    // through, which reads as "cancelled". Where you are inside the current
    // lesson is the hero card's progress ring's job.
    //
    // Index 0 is skipped too — a line pinned to the very top of the card marks
    // nothing, and the hero already says NOW.
    final int nowIndex = isToday && showNowLine
        ? day.lessons.indexWhere((ResolvedLesson l) => !l.isPast(at))
        : -1;

    for (int i = 0; i < day.lessons.length; i++) {
      final ResolvedLesson lesson = day.lessons[i];

      if (i == nowIndex && i > 0) {
        rows.add(const _NowLine());
      }

      final Widget row = ULessonRow(
        lesson: lesson,
        isPast: isToday && lesson.isPast(at),
        onTap: onTapLesson == null ? null : () => onTapLesson!(lesson),
      );

      rows.add(animateEntry ? UEnter(index: i, child: row) : row);

      // The quiet "20 min break" line.
      if (i < day.lessons.length - 1) {
        final int gap = minutesBetween(lesson.end, day.lessons[i + 1].start);
        if (gap >= _minBreakMinutes) {
          rows.add(UBreakRow(minutes: gap));
        }
      }
    }

    return USurface(
      padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// A thin amber line with a dot: everything above this is done.
class _NowLine extends StatelessWidget {
  const _NowLine();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: USpace.s8),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 6,
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: UColor.now,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Expanded(
            child: ColoredBox(color: UColor.now, child: SizedBox(height: 1)),
          ),
        ],
      ),
    ),
  );
}
