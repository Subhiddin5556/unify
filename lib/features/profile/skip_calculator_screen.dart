import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import 'attendance_card.dart';
import 'profile_cards.dart';

/// Opens the skip calculator.
Future<void> openSkipCalculator(
  BuildContext context,
) => Navigator.of(context).push<void>(
  PageRouteBuilder<void>(
    pageBuilder: (BuildContext context, _, _) => const SkipCalculatorScreen(),
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child,
        ) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: UMotion.easeOut)),
          child: FadeTransition(opacity: animation, child: child),
        ),
    transitionDuration: UMotion.standard,
    reverseTransitionDuration: UMotion.standard,
  ),
);

/// How many more lessons a student can miss, and which days that covers.
///
/// The attendance card says how much of the allowance is gone. This answers
/// the question a student is actually asking when they look at it — *can I
/// miss Thursday* — and it answers it with their own timetable rather than
/// with arithmetic they have to do themselves.
///
/// Two halves, and the second is the point. The first is subtraction: the
/// limit minus what the register has already counted. The second lists the
/// teaching days ahead with what each one costs, and lets them be ticked off,
/// so "I have eighteen left" becomes "that is Thursday, Friday and the Monday
/// after, and not the Tuesday". Both are facts about data already on the
/// phone; nothing here predicts anything, and no number is rounded in the
/// student's favour.
///
/// It is a calculator and says so. Ticking a day changes nothing anywhere —
/// not the register, not the portal, not a reminder — and the selection is
/// gone when the screen closes.
class SkipCalculatorScreen extends ConsumerStatefulWidget {
  const SkipCalculatorScreen({super.key});

  @override
  ConsumerState<SkipCalculatorScreen> createState() =>
      _SkipCalculatorScreenState();
}

class _SkipCalculatorScreenState extends ConsumerState<SkipCalculatorScreen> {
  /// The days being considered, by date key, so a rebuild on a new sync does
  /// not lose the selection to a fresh `DateTime` instance.
  final Set<String> _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final StudentContext? synced = ref.watch(studentContextProvider).value;
    final TimetableData data = synced?.data ?? TimetableData.empty;
    final DateTime now = ref.watch(nowProvider)();

    final CourseAttendance overall = overallAttendance(data.subjects);
    final SkipBudget budget = SkipBudget(
      used: data.absenceHours?.toDouble() ?? overall.absences,
      limit: data.effectiveAbsenceLimit,
    );
    final List<SkippableDay> ahead = skippableDays(data: data, from: now);

    // Only days still on the list can be selected: a sync that removes a
    // lesson must not leave a phantom day in the total.
    final Set<String> live = <String>{
      for (final SkippableDay day in ahead) Dates.key(day.date),
    };
    _selected.retainWhere(live.contains);

    final int planned = ahead
        .where((SkippableDay day) => _selected.contains(Dates.key(day.date)))
        .fold(0, (int sum, SkippableDay day) => sum + day.cost);

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.skipScreenTitle,
        leading: UPressable(
          onTap: () => Navigator.of(context).pop(),
          haptic: UPressHaptic.selection,
          semanticLabel: l10n.back,
          child: const Padding(
            padding: EdgeInsets.all(USpace.s12),
            child: Icon(UIcons.back, size: 24, color: UColor.textPrimary),
          ),
        ),
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s8,
              USpace.screenX,
              USpace.s40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                _Budget(
                  budget: budget,
                  fromPortal: data.absenceLimitIsFromPortal,
                  ahead: ahead,
                  l10n: l10n,
                ),
                if (ahead.isEmpty) ...<Widget>[
                  const SizedBox(height: USpace.s24),
                  _NothingAhead(l10n: l10n),
                ] else ...<Widget>[
                  const SizedBox(height: USpace.s24),
                  _Plan(
                    days: ahead,
                    selected: _selected,
                    budget: budget,
                    planned: planned,
                    now: now,
                    l10n: l10n,
                    onToggle: (SkippableDay day) => setState(() {
                      final String key = Dates.key(day.date);
                      if (!_selected.remove(key)) {
                        _selected.add(key);
                      }
                    }),
                    onClear: () => setState(_selected.clear),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// What is left, in one figure.
class _Budget extends StatelessWidget {
  const _Budget({
    required this.budget,
    required this.fromPortal,
    required this.ahead,
    required this.l10n,
  });

  final SkipBudget budget;

  /// Whether the limit is the portal's own. Said out loud: the two are not
  /// equally trustworthy, and a student reading the number deserves to know
  /// which one they are looking at.
  final bool fromPortal;

  final List<SkippableDay> ahead;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final Color tone = switch (budget.standing) {
      AbsenceStanding.safe => UColor.safe,
      AbsenceStanding.warning => UColor.now,
      AbsenceStanding.critical => UColor.danger,
    };
    final int days = affordableDays(budget, ahead);

    return UProfileCard(
      icon: UIcons.attendance,
      title: l10n.attendanceHeading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // The figure, then what it is out of — the opposite emphasis to the
          // attendance card, which leads on what has been used. Both are the
          // same subtraction; this screen exists for the half that is left.
          Text(
            l10n.skipRemaining(formatAbsences(budget.remaining)),
            style: UText.largeTitle.copyWith(color: tone).tabular,
          ),
          const SizedBox(height: 2),
          Text(
            l10n.skipRemainingOf(budget.limit),
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
          ),
          const SizedBox(height: USpace.s16),
          UAbsenceBar(used: budget.used, limit: budget.limit, tone: tone),
          const SizedBox(height: USpace.s16),
          if (budget.isOver)
            UCardWarning(
              critical: true,
              text: l10n.skipOverBy(formatAbsences(budget.over)),
            )
          else if (budget.isSpent)
            UCardWarning(critical: true, text: l10n.skipSpent)
          else
            Text(
              l10n.skipAffordableDays(days),
              style: UText.body.copyWith(color: UColor.textPrimary),
            ),
          const SizedBox(height: USpace.s12),
          Text(
            fromPortal ? l10n.skipLimitFromPortal : l10n.skipLimitStated,
            style: UText.footnote.copyWith(color: UColor.textTertiary),
          ),
        ],
      ),
    );
  }
}

/// The days ahead, and what ticking them would cost.
class _Plan extends StatelessWidget {
  const _Plan({
    required this.days,
    required this.selected,
    required this.budget,
    required this.planned,
    required this.now,
    required this.l10n,
    required this.onToggle,
    required this.onClear,
  });

  final List<SkippableDay> days;
  final Set<String> selected;
  final SkipBudget budget;

  /// The lessons the ticked days come to.
  final int planned;

  final DateTime now;
  final L l10n;
  final void Function(SkippableDay day) onToggle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final SkipBudget after = budget.plus(planned.toDouble());
    final bool wouldPass = planned > 0 && after.used > after.limit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: USpace.s4, bottom: USpace.s8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.skipPlanTitle,
                  style: UText.footnote.copyWith(color: UColor.textSecondary),
                ),
              ),
              // Only once there is something to clear: a control that does
              // nothing is a control a student has to work out.
              if (planned > 0)
                UPressable(
                  onTap: onClear,
                  haptic: UPressHaptic.selection,
                  semanticLabel: l10n.skipClear,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: USpace.s8,
                      vertical: USpace.s4,
                    ),
                    child: Text(
                      l10n.skipClear,
                      style: UText.footnote.copyWith(color: UColor.now),
                    ),
                  ),
                ),
            ],
          ),
        ),
        USurface(
          clip: true,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < days.length; i++) ...<Widget>[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: USpace.s16),
                    child: ColoredBox(
                      color: UColor.hairline,
                      child: SizedBox(height: 1, width: double.infinity),
                    ),
                  ),
                _DayRow(
                  day: days[i],
                  isSelected: selected.contains(Dates.key(days[i].date)),
                  now: now,
                  l10n: l10n,
                  onTap: () => onToggle(days[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: USpace.s12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: USpace.s4),
          child: planned == 0
              ? Text(
                  l10n.skipPlanHint,
                  style: UText.footnote.copyWith(color: UColor.textTertiary),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.skipWouldLeave(
                        formatAbsences(after.used),
                        after.limit,
                      ),
                      style: UText.subheadline
                          .copyWith(
                            color: wouldPass
                                ? UColor.danger
                                : UColor.textPrimary,
                          )
                          .tabular,
                    ),
                    if (wouldPass) ...<Widget>[
                      const SizedBox(height: USpace.s4),
                      Text(
                        l10n.skipWouldPass,
                        style: UText.footnote.copyWith(color: UColor.danger),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// One day: when it is, what is on, and what missing it costs.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.isSelected,
    required this.now,
    required this.l10n,
    required this.onTap,
  });

  final SkippableDay day;
  final bool isSelected;
  final DateTime now;
  final L l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final int offset = Dates.between(Dates.only(now), day.date);
    final String when = switch (offset) {
      0 => l10n.skipToday,
      1 => l10n.skipTomorrow,
      _ => DateFormat('EEEE, d MMM', locale).format(day.date),
    };

    return UPressable(
      onTap: onTap,
      haptic: UPressHaptic.selection,
      semanticLabel: when,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: USpace.s16,
          vertical: USpace.s12,
        ),
        child: Row(
          children: <Widget>[
            // A tick rather than a switch: the row is a choice in a list, not
            // a setting, and nothing is saved when it is tapped.
            _Tick(isSelected: isSelected),
            const SizedBox(width: USpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    when,
                    style: UText.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    day.subjects.join('  ·  '),
                    style: UText.footnote.copyWith(
                      color: UColor.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: USpace.s8),
            Text(
              l10n.skipDayLessons(day.cost),
              style: UText.footnote
                  .copyWith(
                    color: isSelected ? UColor.now : UColor.textSecondary,
                  )
                  .tabular,
            ),
          ],
        ),
      ),
    );
  }
}

/// The selection box on a day row.
class _Tick extends StatelessWidget {
  const _Tick({required this.isSelected});

  final bool isSelected;

  static const double _size = 22;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: UMotion.quick,
    curve: UMotion.easeOut,
    width: _size,
    height: _size,
    decoration: ShapeDecoration(
      color: isSelected ? UColor.now : UColor.surfaceHighest,
      shape: USquircle.border(_size / 2),
    ),
    child: isSelected
        ? const Center(
            child: Icon(UIcons.check, size: 14, color: UColor.onBrand),
          )
        : null,
  );
}

/// Nothing left on the timetable to miss.
class _NothingAhead extends StatelessWidget {
  const _NothingAhead({required this.l10n});

  final L l10n;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: USpace.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.skipNothingAhead, style: UText.body),
        const SizedBox(height: USpace.s4),
        Text(
          l10n.skipNothingAheadSub,
          style: UText.subheadline.copyWith(color: UColor.textTertiary),
        ),
      ],
    ),
  );
}
