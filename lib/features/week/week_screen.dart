import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/chips.dart';
import '../../design/components/clock.dart';
import '../../design/components/day_strip.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/haptics.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../l10n/app_localizations.dart';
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
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final DateTime today = Dates.only(ref.read(nowProvider)());
    _anchor = Dates.addDays(today, -_span);
    _selected = Dates.only(widget.initialDate ?? today);
    _controller = PageController(initialPage: _pageFor(_selected));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int _pageFor(DateTime date) => Dates.between(_anchor, date);
  DateTime _dateFor(int page) => Dates.addDays(_anchor, page);

  /// Jumps to [date] — used by the Tomorrow card on Today.
  void showDate(DateTime date) {
    final DateTime target = Dates.only(date);
    setState(() => _selected = target);
    _controller.jumpToPage(_pageFor(target));
  }

  void _onPageChanged(int page) {
    UHaptics.selection();
    setState(() => _selected = _dateFor(page));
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
        eyebrow: UEyebrow(
          DateFormat('MMMM y', locale).format(_selected),
          tabularFigures: true,
        ),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: USpace.s16,
                vertical: USpace.s8,
              ),
              child: UDayStrip(
                days: _weekEntries(data, _selected),
                selected: _selected,
                today: today,
                onSelect: _select,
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
        UDayStripEntry(date: date, hasChanges: day?.hasChanges ?? false),
      );
    }
    return entries;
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

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        USpace.screenX,
        USpace.s8,
        USpace.screenX,
        USpace.s40 + MediaQuery.paddingOf(context).bottom,
      ),
      child: day.hasLessons
          ? UDayTimeline(
              day: day,
              now: now,
              onTapLesson: onTapLesson,
              // Entry animation belongs to arriving on a screen, not to every
              // swipe between days.
              animateEntry: false,
            )
          : DayEmptyState(day: day, compact: true),
    );
  }
}
