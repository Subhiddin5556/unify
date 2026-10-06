import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/chips.dart';
import '../../design/components/clock.dart';
import '../../design/components/day_strip.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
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
import '../search/search_screen.dart';
import '../shared/day_empty_state.dart';
import '../shared/day_timeline.dart';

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

  /// Jumps to [date] — used by the Tomorrow card on Today.
  void showDate(DateTime date) {
    final DateTime target = Dates.only(date);
    setState(() => _selected = target);
    _controller.jumpToPage(_pageFor(target));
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

  /// Apple Calendar's pattern: a magnifier in the bar, and picking a result
  /// takes you to the day it is on, in context, rather than to a detail page.
  Future<void> _openSearch() async {
    final DateTime? picked = await openTimetableSearch(context);
    if (picked != null && mounted) {
      showDate(picked);
    }
  }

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
          _eyebrowFor(data, locale),
          tabularFigures: true,
        ),
        trailing: Semantics(
          button: true,
          label: l10n.searchOpen,
          child: UPressable(
            onTap: _openSearch,
            haptic: UPressHaptic.selection,
            child: const Padding(
              // 48dp of touch target around a 24dp icon.
              padding: EdgeInsets.all(USpace.s12),
              child: Icon(UIcons.search, size: 24, color: UColor.textPrimary),
            ),
          ),
        ),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: USpace.s16,
                vertical: USpace.s8,
              ),
              // A PageView has to be given a height, and the strip's is driven
              // by its two lines of text — so it scales with them. Hard-coding
              // 72 overflowed by six pixels at 1.3x, which readme §4.3 forbids.
              // 28 is the fixed part: vertical padding, the two gaps and the
              // change dot; 44 is the two text lines at 1.0.
              child: SizedBox(
                height: 28 + MediaQuery.textScalerOf(context).scale(44),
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
          isOff: _isOff(data, date, day),
        ),
      );
    }
    return entries;
  }

  /// A holiday, or a day inside a break — drawn dim in the strip, so a week
  /// with nothing in it reads as deliberate rather than as missing data.
  bool _isOff(StudentContext? data, DateTime date, ResolvedDay? day) {
    if (data == null) {
      return false;
    }
    if (holidayOn(date, data.data.holidays) != null) {
      return true;
    }
    for (final AcademicPeriod period in data.data.periods) {
      if (period.contains(date)) {
        return period.kind == PeriodKind.breakTime;
      }
    }
    return false;
  }

  /// "DECEMBER 2026", plus the period if the week has a name worth knowing.
  String _eyebrowFor(StudentContext? data, String locale) {
    final String month = DateFormat('MMMM y', locale).format(_selected);
    if (data == null) {
      return month;
    }
    final Holiday? holiday = holidayOn(_selected, data.data.holidays);
    if (holiday != null) {
      return '$month · ${holiday.name}';
    }
    for (final AcademicPeriod period in data.data.periods) {
      if (period.contains(_selected) && period.kind != PeriodKind.teaching) {
        return '$month · ${period.name}';
      }
    }
    return month;
  }

  ResolvedDay _resolve(StudentContext data, DateTime date) => resolveDay(
    course: data.course,
    subgroup: data.subgroup,
    date: date,
    data: data.data,
  );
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
    final ResolvedDay day = resolveDay(
      course: data!.course,
      subgroup: data!.subgroup,
      date: date,
      data: data!.data,
    );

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

    final Holiday? holiday = holidayOn(date, context_.data.holidays);
    if (holiday != null) {
      return _PeriodBanner(
        eyebrow: l10n.periodKindHoliday,
        title: holiday.name,
        body: l10n.emptyHolidaySub,
        isToday: Dates.sameDay(date, now()),
      );
    }

    for (final AcademicPeriod period in context_.data.periods) {
      if (!period.contains(date) || period.kind == PeriodKind.teaching) {
        continue;
      }
      final DateFormat day = DateFormat('d MMMM', locale);
      return _PeriodBanner(
        eyebrow: _kindLabel(l10n, period.kind),
        title: period.name,
        body: l10n.periodRange(
          day.format(period.startDate),
          day.format(period.endDate),
        ),
        isToday: Dates.sameDay(date, now()),
      );
    }
    return null;
  }

  String _kindLabel(L l10n, PeriodKind kind) => switch (kind) {
    PeriodKind.orientation => l10n.periodKindOrientation,
    PeriodKind.midterm => l10n.periodKindMidterm,
    PeriodKind.exams => l10n.periodKindExams,
    PeriodKind.review => l10n.periodKindReview,
    PeriodKind.breakTime => l10n.periodKindBreak,
    PeriodKind.teaching => l10n.periodKindOrientation,
  };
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
