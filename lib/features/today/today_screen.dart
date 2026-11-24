import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/ambient.dart';
import '../../design/components/chips.dart';
import '../../design/components/clock.dart';
import '../../design/components/hero_card.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/period_card.dart';
import '../../design/components/pressable.dart';
import '../../design/components/refresh.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/academic_period.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../l10n/app_localizations.dart';
import '../shared/changes_card.dart';
import '../shared/day_empty_state.dart';
import '../shared/day_timeline.dart';
import '../shared/offline_note.dart';
import '../shared/resync.dart';
import '../shared/update_card.dart';
import '../stories/stories_row.dart';

/// What's now, what's next, and what the rest of today looks like.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key, this.onOpenDay, this.onTapLesson});

  /// Opens Week on a date — the Tomorrow card uses this.
  final ValueChanged<DateTime>? onOpenDay;

  final ValueChanged<ResolvedLesson>? onTapLesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final NowFn now = ref.watch(nowProvider);
    final AsyncValue<StudentContext?> context_ = ref.watch(
      studentContextProvider,
    );

    final DateTime today = Dates.only(now());
    final String locale = Localizations.localeOf(context).toLanguageTag();

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.tabToday,
        background: UAmbientGlow(now: now()),
        eyebrow: UEyebrow(
          DateFormat('EEEE, d MMMM', locale).format(today),
          tabularFigures: true,
        ),
        trailing: context_.value == null ? null : const SizedBox.shrink(),
        slivers: <Widget>[
          URefreshControl(onRefresh: () => resync(ref)),
          // Above the feed and outside its side padding, so the row can run
          // off the right edge the way a scrolling row should. It collapses
          // to nothing when there is no story and no right to post one, and
          // then this line costs the screen zero pixels.
          const SliverToBoxAdapter(child: StoriesRow()),
          switch (context_) {
            AsyncData<StudentContext?>(value: final StudentContext? data) =>
              data == null
                  ? const SliverToBoxAdapter(child: SizedBox.shrink())
                  : _TodayBody(
                      data: data,
                      today: today,
                      now: now,
                      onOpenDay: onOpenDay,
                      onTapLesson: onTapLesson,
                    ),
            AsyncError<StudentContext?>() => const SliverToBoxAdapter(
              child: SizedBox.shrink(),
            ),
            _ => const SliverToBoxAdapter(child: SizedBox.shrink()),
          },
        ],
      ),
    );
  }
}

class _TodayBody extends ConsumerWidget {
  const _TodayBody({
    required this.data,
    required this.today,
    required this.now,
    this.onOpenDay,
    this.onTapLesson,
  });

  final StudentContext data;
  final DateTime today;
  final NowFn now;
  final ValueChanged<DateTime>? onOpenDay;
  final ValueChanged<ResolvedLesson>? onTapLesson;

  ResolvedDay _resolve(DateTime date) =>
      resolveDay(date: date, data: data.data);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppUpdate? update = ref.watch(appUpdateProvider).value;
    final ResolvedDay day = _resolve(today);
    final DateTime tomorrowDate = Dates.addDays(today, 1);
    final ResolvedDay tomorrow = _resolve(tomorrowDate);
    final PeriodNotice? notice = periodNotice(today, data.data.periods);

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        USpace.screenX,
        USpace.s8,
        USpace.screenX,
        USpace.s40 + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverList(
        delegate: SliverChildListDelegate(<Widget>[
          if (data.isOffline) OfflineNote(syncedAt: data.syncedAt, now: now()),
          // Below the offline note and above everything else. A newer release
          // is worth one line; it is not worth outranking "you are looking at
          // yesterday's timetable".
          if (update != null && update.isWorthOffering) ...<Widget>[
            UpdateCard(update: update),
            const SizedBox(height: USpace.s24),
          ],
          // What the last sync moved under them. Above the lessons, because a
          // class that has been dropped outranks the ones that have not, and
          // gone entirely once the days it affected are past.
          if (data.changes.isNotEmpty) ...<Widget>[
            ChangesCard(changes: data.changes, onOpenDay: onOpenDay),
            const SizedBox(height: USpace.s24),
          ],
          // The academic year, when it has something to say. Above the lessons
          // because "midterms start on Monday" outranks any single Tuesday,
          // and absent on an ordinary week so it never becomes furniture.
          if (notice != null) ...<Widget>[
            UPeriodCard(notice: notice),
            const SizedBox(height: USpace.s24),
          ],
          if (day.hasLessons) ...<Widget>[
            // Only the hero's ring and countdown tick; the rest of the screen
            // is still.
            _Hero(day: day, now: now),
            const SizedBox(height: USpace.s24),
            UDayTimeline(day: day, now: now, onTapLesson: onTapLesson),
          ] else
            DayEmptyState(day: day),
          if (day.state != DayState.beforeSemester &&
              day.state != DayState.afterSemester)
            _TomorrowSlot(
              today: day,
              tomorrow: tomorrow,
              now: now,
              onTap: onOpenDay == null ? null : () => onOpenDay!(tomorrowDate),
            ),
        ]),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.day, required this.now});

  final ResolvedDay day;
  final NowFn now;

  @override
  Widget build(BuildContext context) => UClock(
    // Which of the three states applies only changes on a lesson boundary.
    interval: const Duration(seconds: 20),
    now: now,
    builder: (BuildContext context, DateTime at) {
      final ResolvedLesson? current = day.currentAt(at);
      final ResolvedLesson? next = day.nextAfter(at);
      final UHeroState state = switch ((current, next)) {
        (final ResolvedLesson lesson?, _) => UHeroNow(lesson),
        (null, final ResolvedLesson lesson?) => UHeroNext(lesson),
        _ => UHeroDone(register: registerFor(day)),
      };
      return UHeroCard(state: state, now: now);
    },
  );
}

/// The Tomorrow card, for as long as today still has something to come.
///
/// **Gone from the moment the last lesson ends.** The hero above it then says
/// "You're done for today" and what the register made of the day, and that is
/// the whole of what the screen has to say: a day that is finished is finished,
/// and a card underneath already naming tomorrow's 08:00 turned the one moment
/// a student has nothing left to do back into a countdown. Tomorrow is still a
/// swipe away on Week, and the card is back the next morning.
///
/// A day with no lessons at all is a different thing and keeps its card — a
/// weekend, or a holiday, is not a day anybody finished, and "no classes
/// tomorrow. Sleep in." is the most useful line on a Saturday.
///
/// It is inside its own [UClock] because the answer changes on a lesson
/// boundary rather than on a rebuild, on the same twenty seconds the hero
/// switches state on — so the card leaves the screen when the day ends rather
/// than at the next sync.
class _TomorrowSlot extends StatelessWidget {
  const _TomorrowSlot({
    required this.today,
    required this.tomorrow,
    required this.now,
    this.onTap,
  });

  final ResolvedDay today;
  final ResolvedDay tomorrow;
  final NowFn now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => UClock(
    interval: const Duration(seconds: 20),
    now: now,
    builder: (BuildContext context, DateTime at) {
      // The same three-way the hero resolves: a day is over once it had
      // lessons and none of them is running or still ahead.
      final bool dayIsOver =
          today.hasLessons &&
          today.currentAt(at) == null &&
          today.nextAfter(at) == null;
      if (dayIsOver) {
        return const SizedBox.shrink();
      }
      // The gap belongs to the card, so it goes when the card does.
      return Padding(
        padding: const EdgeInsets.only(top: USpace.s24),
        child: _TomorrowCard(day: tomorrow, onTap: onTap),
      );
    },
  );
}

/// "4 classes · first at 08:00 · Linear Algebra". Tapping opens that day.
class _TomorrowCard extends StatelessWidget {
  const _TomorrowCard({required this.day, this.onTap});

  final ResolvedDay day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final ResolvedLesson? first = day.firstActive;
    final int count = day.activeCount;

    final String line = count == 0
        ? l10n.tomorrowNone
        : l10n.tomorrowSummary(count, first!.start.format(), first.subject);

    return UPressable(
      onTap: count == 0 ? null : onTap,
      haptic: UPressHaptic.selection,
      scale: 1,
      dim: 0.7,
      child: USurface(
        padding: const EdgeInsets.all(USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            UEyebrow(l10n.eyebrowTomorrow),
            const SizedBox(height: USpace.s8),
            Text(
              line,
              style: UText.callout.tabular,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
