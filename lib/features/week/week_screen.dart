import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/chips.dart';
import '../../design/components/clock.dart';
import '../../design/components/day_strip.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/components/refresh.dart';
import '../../design/haptics.dart';
import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/academic_period.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../search/search_screen.dart';
import '../shared/day_empty_state.dart';
import '../shared/day_timeline.dart';
import '../shared/resync.dart';

/// The week, a day at a time.
///
/// Swiping runs continuously across week boundaries rather than stopping at
/// Saturday, and the strip follows along.
class WeekScreen extends ConsumerStatefulWidget {
  const WeekScreen({super.key, this.initialDate, this.onTapLesson});

  final DateTime? initialDate;
  final ValueChanged<ResolvedLesson>? onTapLesson;

  @override
  ConsumerState<WeekScreen> createState() => WeekScreenState();
}

class WeekScreenState extends ConsumerState<WeekScreen> {
  /// Swiping spans roughly a year either way, which covers any semester.
  static const int _span = 200;

  late DateTime _anchor;
  late PageController _controller;

  /// The strip's own controller. Swiping the days below moves one day at a
  /// time, which is right for reading a week but useless for finding one:
  /// reaching exam week took thirty swipes. Swiping the strip moves a week.
  late PageController _weekController;
  late DateTime _weekAnchor;

  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final DateTime today = Dates.only(ref.read(nowProvider)());
    _anchor = Dates.addDays(today, -_span);
    _weekAnchor = Dates.startOfWeek(_anchor);
    _selected = Dates.only(widget.initialDate ?? today);
    _controller = PageController(initialPage: _pageFor(_selected));
    _weekController = PageController(initialPage: _weekPageFor(_selected));
  }

  @override
  void dispose() {
    _controller.dispose();
    _weekController.dispose();
    super.dispose();
  }

  int _pageFor(DateTime date) => Dates.between(_anchor, date);
  DateTime _dateFor(int page) => Dates.addDays(_anchor, page);

  int _weekPageFor(DateTime date) =>
      Dates.between(_weekAnchor, Dates.startOfWeek(date)) ~/ 7;
  DateTime _mondayFor(int page) => Dates.addDays(_weekAnchor, page * 7);

  /// Jumps to [date] — used by the Tomorrow card on Today, and by a tap on a
  /// notification or a home screen widget.
  ///
  /// Both controllers are checked. `jumpToPage` on a controller no `PageView`
  /// has attached to throws, and this can be called before the Week tab has
  /// ever been laid out — a notification tapped from the lock screen opens
  /// the app straight onto a date. The strip was guarded and the day pager
  /// was not, which is the kind of asymmetry that is only ever an oversight.
  void showDate(DateTime date) {
    final DateTime target = Dates.only(date);
    setState(() => _selected = target);
    if (_controller.hasClients) {
      _controller.jumpToPage(_pageFor(target));
    }
    if (_weekController.hasClients) {
      _weekController.jumpToPage(_weekPageFor(target));
    }
  }

  void _onPageChanged(int page) {
    UHaptics.selection();
    final DateTime date = _dateFor(page);
    setState(() => _selected = date);
    // Keep the strip on the week the day belongs to, without animating it from
    // under the finger that is still on the page.
    final int week = _weekPageFor(date);
    if (_weekController.hasClients && _weekController.page?.round() != week) {
      _weekController.jumpToPage(week);
    }
  }

  /// The strip was swiped: keep the weekday, change the week.
  void _onWeekChanged(int page) {
    UHaptics.selection();
    final DateTime monday = _mondayFor(page);
    final DateTime next = Dates.addDays(monday, _selected.weekday - 1);
    setState(() => _selected = next);
    if (_controller.hasClients) {
      _controller.jumpToPage(_pageFor(next));
    }
  }

  /// A magnifier in the bar. A result opens that lesson's own sheet, over the
  /// results, so Week is still on the day it was on when search closes.
  Future<void> _openSearch() => openTimetableSearch(context);

  void _select(DateTime date) {
    setState(() => _selected = date);
    _controller.animateToPage(
      _pageFor(date),
      duration: UMotion.standard,
      curve: UMotion.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final NowFn now = ref.watch(nowProvider);
    final DateTime today = Dates.only(now());
    final StudentContext? data = ref.watch(studentContextProvider).value;
    final String locale = Localizations.localeOf(context).toLanguageTag();

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.tabWeek,
        // The month, and what this week is for — "DECEMBER 2026 · MIDTERM R/2".
        // Scrolling ahead is only useful if it says what you are scrolling
        // past, and the strip cannot carry that without inventing a colour.
        eyebrow: UEyebrow(
          _eyebrowFor(data, locale, L.of(context)),
          tabularFigures: true,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Only while it would do something. Three weeks out, the only way
            // back to today was swiping there — and a student who has gone
            // looking at December has no idea how far they have come. It is
            // absent on today itself, where it would be a button that looks
            // tappable and is not.
            if (!Dates.sameDay(_selected, today))
              Semantics(
                button: true,
                child: UPressable(
                  onTap: () => showDate(today),
                  haptic: UPressHaptic.selection,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: USpace.s8,
                      vertical: USpace.s12,
                    ),
                    child: Text(
                      l10n.weekBackToToday,
                      style: UText.subheadline.copyWith(
                        color: UColor.now,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            Semantics(
              button: true,
              label: l10n.searchOpen,
              child: UPressable(
                onTap: _openSearch,
                haptic: UPressHaptic.selection,
                child: const Padding(
                  // 48dp of touch target around a 24dp icon.
                  padding: EdgeInsets.all(USpace.s12),
                  child: Icon(
                    UIcons.search,
                    size: 24,
                    color: UColor.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
        slivers: <Widget>[
          URefreshControl(onRefresh: () => resync(ref)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: USpace.s16,
                vertical: USpace.s8,
              ),
              // A PageView has to be given a height, and the strip is the
              // only thing that knows what is inside one of these. It works
              // its own height out from the two line heights it draws — see
              // UDayStrip.height, and the six-pixel overflow that came of
              // scaling a constant instead.
              child: SizedBox(
                height: UDayStrip.height(context),
                child: PageView.builder(
                  controller: _weekController,
                  onPageChanged: _onWeekChanged,
                  itemCount: (_span * 2) ~/ 7 + 1,
                  itemBuilder: (BuildContext context, int page) => UDayStrip(
                    days: _weekEntries(data, _mondayFor(page)),
                    selected: _selected,
                    today: today,
                    onSelect: _select,
                  ),
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            child: PageView.builder(
              controller: _controller,
              onPageChanged: _onPageChanged,
              itemCount: _span * 2 + 1,
              itemBuilder: (BuildContext context, int page) => _DayPage(
                date: _dateFor(page),
                data: data,
                now: now,
                onTapLesson: widget.onTapLesson,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Monday to Saturday, plus Sunday only when it actually has lessons.
  List<UDayStripEntry> _weekEntries(StudentContext? data, DateTime inWeek) {
    final DateTime monday = Dates.startOfWeek(inWeek);
    final List<UDayStripEntry> entries = <UDayStripEntry>[];

    for (int i = 0; i < 7; i++) {
      final DateTime date = Dates.addDays(monday, i);
      final ResolvedDay? day = data == null ? null : _resolve(data, date);
      final bool isSunday = date.weekday == DateTime.sunday;
      if (isSunday && (day == null || !day.hasLessons)) {
        continue;
      }
      entries.add(
        UDayStripEntry(
          date: date,
          hasChanges: day?.hasChanges ?? false,
          isOff: _isOff(day),
        ),
      );
    }
    return entries;
  }

  /// A weekday inside the semester with nothing on it — drawn dim in the strip,
  /// so a week with a gap in it reads as a day off rather than as missing data.
  ///
  /// The university's holiday list used to say which days these were. The
  /// portal does not publish one: it simply sends no lessons, which for a
  /// student is the same fact arriving by a quieter route.
  bool _isOff(ResolvedDay? day) =>
      day != null &&
      !day.hasLessons &&
      (day.state == DayState.free || day.state == DayState.weekend);

  /// "DECEMBER 2026", plus the period if the week has a name worth knowing.
  String _eyebrowFor(StudentContext? data, String locale, L l10n) {
    final String month = DateFormat('MMMM y', locale).format(_selected);
    if (data == null) {
      return month;
    }
    for (final AcademicPeriod period in data.data.periods) {
      if (period.contains(_selected) && period.kind != PeriodKind.teaching) {
        return '$month · ${l10n.periodKind(period.kind)}';
      }
    }
    return month;
  }

  ResolvedDay _resolve(StudentContext data, DateTime date) =>
      resolveDay(date: date, data: data.data);
}

class _DayPage extends StatelessWidget {
  const _DayPage({
    required this.date,
    required this.data,
    required this.now,
    this.onTapLesson,
  });

  final DateTime date;
  final StudentContext? data;
  final NowFn now;
  final ValueChanged<ResolvedLesson>? onTapLesson;

  @override
  Widget build(BuildContext context) {
    if (data == null) {
      return const SizedBox.shrink();
    }
    final ResolvedDay day = resolveDay(date: date, data: data!.data);

    final Widget? banner = _banner(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        USpace.screenX,
        USpace.s8,
        USpace.screenX,
        USpace.s40 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (banner != null) ...<Widget>[
            banner,
            const SizedBox(height: USpace.s16),
          ],
          day.hasLessons
              ? UDayTimeline(
                  day: day,
                  now: now,
                  onTapLesson: onTapLesson,
                  // Entry animation belongs to arriving on a screen, not to
                  // every swipe between days.
                  animateEntry: false,
                )
              : DayEmptyState(day: day, compact: true),
        ],
      ),
    );
  }

  /// What the academic year says about this day, when it says anything.
  ///
  /// Swiping ahead used to carry this in the screen's eyebrow alone — eleven
  /// uppercase pixels above the title — so a midterm week looked exactly like
  /// a teaching week, because it has the same lessons in it. Swiping two weeks
  /// forward and finding nothing was the reported symptom. The banner says it
  /// on the page itself, and only when there is something to say: an ordinary
  /// teaching day gets nothing.
  Widget? _banner(BuildContext context) {
    final StudentContext? context_ = data;
    if (context_ == null) {
      return null;
    }
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();

    for (final AcademicPeriod period in context_.data.periods) {
      if (!period.contains(date) || period.kind == PeriodKind.teaching) {
        continue;
      }
      final DateFormat day = DateFormat('d MMMM', locale);
      return _PeriodBanner(
        // The eyebrow says what kind of week it is; the title says when it
        // runs. The sessions are read out of the timetable rather than out of
        // a calendar someone typed in, so they have no name of their own —
        // and the dates are the more useful half anyway.
        eyebrow: l10n.periodKind(period.kind),
        title: l10n.periodRange(
          day.format(period.startDate),
          day.format(period.endDate),
        ),
        body: l10n.examCount(_examsIn(context_, period)),
        isToday: Dates.sameDay(date, now()),
      );
    }
    return null;
  }

  /// How many exams the session holds — the thing a student actually wants to
  /// know when they scroll ahead and find a week with a name.
  int _examsIn(StudentContext data, AcademicPeriod period) => data.data.dated
      .where(
        (DatedLesson lesson) =>
            lesson.type.isAssessment &&
            !lesson.isCancelled &&
            period.contains(lesson.date),
      )
      .length;
}

/// One line about the week, above the day's lessons.
class _PeriodBanner extends StatelessWidget {
  const _PeriodBanner({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.isToday,
  });

  final String eyebrow;
  final String title;
  final String body;

  /// Amber is now, blue is next — the rule the lesson rows follow, applied to
  /// the day you are looking at rather than to the lesson.
  final bool isToday;

  @override
  Widget build(BuildContext context) => USurface(
    padding: const EdgeInsets.all(USpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        UEyebrow(eyebrow, color: isToday ? UColor.now : UColor.next),
        const SizedBox(height: USpace.s4),
        Text(title, style: UText.title3),
        const SizedBox(height: USpace.s4),
        Text(
          body,
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
        ),
      ],
    ),
  );
}
