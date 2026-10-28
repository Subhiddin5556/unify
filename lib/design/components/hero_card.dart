import 'package:flutter/widgets.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';
import 'chips.dart';
import 'clock.dart';
import 'lesson_row.dart';
import 'progress_ring.dart';

/// What the Today hero is saying right now.
sealed class UHeroState {
  const UHeroState();
}

/// A class is happening. Amber, with a progress ring.
final class UHeroNow extends UHeroState {
  const UHeroNow(this.lesson);
  final ResolvedLesson lesson;
}

/// Between classes. Blue, with a countdown.
final class UHeroNext extends UHeroState {
  const UHeroNext(this.lesson);
  final ResolvedLesson lesson;
}

/// The last class is over.
final class UHeroDone extends UHeroState {
  const UHeroDone({this.tomorrowFirst});

  /// Tomorrow's first class, when there is one.
  final ResolvedLesson? tomorrowFirst;
}

/// The card at the top of Today. The subject and the time are the biggest things
/// on the screen, which is the whole point of the app.
class UHeroCard extends StatelessWidget {
  const UHeroCard({super.key, required this.state, this.now = DateTime.now});

  final UHeroState state;

  /// Where "now" comes from. A test passes a clock that does not move.
  final NowFn now;

  @override
  Widget build(BuildContext context) => USurface(
    padding: const EdgeInsets.all(USpace.s20),
    child: switch (state) {
      final UHeroNow s => _NowBody(lesson: s.lesson, now: now),
      final UHeroNext s => _NextBody(lesson: s.lesson, now: now),
      final UHeroDone s => _DoneBody(tomorrowFirst: s.tomorrowFirst),
    },
  );
}

/// "10:30–11:50 · Room 204", and the kind of lesson only when it is not a
/// lecture.
///
/// Two facts, so it stays on one line next to the countdown ring. "Lecture"
/// used to be the third and wrapped a single word onto a second row; the
/// teacher's name would do the same, and it is one tap away on the lesson
/// itself. This is the card you glance at between buildings — it answers when
/// and where, and stops.
String _details(L l10n, ResolvedLesson lesson) {
  final List<String> parts = <String>[
    l10n.timeRange(lesson.start.format(), lesson.end.format()),
    if (lesson.room != null && lesson.room!.isNotEmpty)
      formatRoom(l10n, lesson.room!),
    if (lesson.type != LessonType.lecture) l10n.lessonType(lesson.type),
  ];
  return parts.join(' · ');
}

class _NowBody extends StatelessWidget {
  const _NowBody({required this.lesson, required this.now});

  final ResolvedLesson lesson;
  final NowFn now;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              UEyebrow(l10n.eyebrowNow, color: UColor.now),
              const SizedBox(height: USpace.s8),
              Text(
                lesson.subject,
                style: UText.title1,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: USpace.s4),
              Text(
                _details(l10n, lesson),
                style: UText.subheadline
                    .copyWith(color: UColor.textSecondary)
                    .tabular,
                maxLines: 2,
              ),
            ],
          ),
        ),
        const SizedBox(width: USpace.s16),
        // Only this corner ticks. The rest of Today is still.
        UClock(
          now: now,
          builder: (BuildContext context, DateTime at) {
            final int minutesLeft =
                (lesson.endsAt.difference(at).inSeconds / 60).ceil();
            return UProgressRing(
              progress: lesson.progressAt(at),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    '${minutesLeft < 0 ? 0 : minutesLeft}',
                    style: UText.headline.tabular,
                  ),
                  Text(
                    l10n.minutesShort,
                    style: UText.caption2.copyWith(color: UColor.textTertiary),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _NextBody extends StatelessWidget {
  const _NextBody({required this.lesson, required this.now});

  final ResolvedLesson lesson;
  final NowFn now;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        UEyebrow(l10n.eyebrowNext, color: UColor.next),
        const SizedBox(height: USpace.s8),
        Text(
          lesson.subject,
          style: UText.title1,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: USpace.s4),
        Text(
          _details(l10n, lesson),
          style: UText.subheadline
              .copyWith(color: UColor.textSecondary)
              .tabular,
          maxLines: 2,
        ),
        const SizedBox(height: USpace.s16),
        // A minute is the smallest unit this ever shows, so it ticks per minute.
        UClock(
          interval: const Duration(seconds: 30),
          now: now,
          builder: (BuildContext context, DateTime at) => Text(
            _countdown(l10n, lesson.startsAt.difference(at)),
            style: UText.countdown,
          ),
        ),
      ],
    );
  }

  String _countdown(L l10n, Duration until) {
    final int totalMinutes = (until.inSeconds / 60).ceil().clamp(0, 1 << 30);
    if (totalMinutes < 60) {
      return l10n.countdownMinutes(totalMinutes);
    }
    return l10n.countdownHoursMinutes(totalMinutes ~/ 60, totalMinutes % 60);
  }
}

class _DoneBody extends StatelessWidget {
  const _DoneBody({this.tomorrowFirst});

  final ResolvedLesson? tomorrowFirst;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.doneForToday, style: UText.title2),
        if (tomorrowFirst != null) ...<Widget>[
          const SizedBox(height: USpace.s8),
          Text(
            l10n.tomorrowFirstAt(
              tomorrowFirst!.start.format(),
              tomorrowFirst!.subject,
            ),
            style: UText.subheadline
                .copyWith(color: UColor.textSecondary)
                .tabular,
          ),
        ],
      ],
    );
  }
}
