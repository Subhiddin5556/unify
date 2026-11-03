import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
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

/// How many more lessons a student can miss, and at what rate.
///
/// The attendance card says how much of the allowance is gone. This answers
/// the question a student is actually asking when they look at it, and it
/// answers it with their own timetable rather than with arithmetic they have
/// to do themselves.
///
/// Two halves. The first is subtraction: the limit minus what the register has
/// already counted. The second is the one that changes a decision — **a
/// pace**: the allowance spread over the teaching days the portal has
/// published between now and a checkpoint, as lessons a day, or as one lesson
/// every so many days. Two lessons a day until the midterm and one lesson
/// every four days until December are the same eighteen absences and two
/// completely different semesters.
///
/// This used to be a list of the next fortnight's days with tick boxes. It
/// answered "can I miss Thursday" and nothing beyond it: a student had to tick
/// their way through a list to find out what they could keep doing, the list
/// stopped a fortnight out, and nothing it was told was ever saved. The rate
/// says the same arithmetic in one line and keeps saying it for the rest of
/// the semester.
///
/// Nothing here predicts anything: every day counted is a day the portal has
/// put lessons on, and no number is rounded in the student's favour.
class SkipCalculatorScreen extends ConsumerStatefulWidget {
  const SkipCalculatorScreen({super.key});

  @override
  ConsumerState<SkipCalculatorScreen> createState() =>
      _SkipCalculatorScreenState();
}

class _SkipCalculatorScreenState extends ConsumerState<SkipCalculatorScreen> {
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

    // To the end of the semester the portal published, and no further. There
    // was a midterm option beside it, which was two answers to one question:
    // a student who has to ration absences is rationing them to the end, and
    // the checkpoint in between changes the number without changing the
    // decision.
    final DateTime? until = data.semester?.endDate;
    final SkipPace? pace = until == null
        ? null
        : skipPace(budget: budget, data: data, from: now, until: until);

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
                  ahead: skippableDays(data: data, from: now),
                  l10n: l10n,
                ),
                const SizedBox(height: USpace.s24),
                if (pace == null || pace.isEmpty)
                  _NothingAhead(l10n: l10n)
                else
                  _Pace(pace: pace, l10n: l10n),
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
    required this.ahead,
    required this.l10n,
  });

  final SkipBudget budget;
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
          // Where the limit came from is said once, on the attendance card
          // where the figure is first met. Repeating it here put a sentence
          // about the university's paperwork under every answer this screen
          // gives, and nobody arriving at a calculator is asking it.
        ],
      ),
    );
  }
}

/// The rate: what the allowance buys every day between now and the checkpoint.
class _Pace extends StatelessWidget {
  const _Pace({required this.pace, required this.l10n});

  final SkipPace pace;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final String date = DateFormat('d MMMM', locale).format(pace.until);

    // Four sentences, and only one of them is a rate. Someone with nothing
    // left is not being told to pace anything, and someone whose allowance
    // covers the whole run-in does not need to ration it by the day.
    final String headline = switch (pace) {
      final SkipPace p when p.isSpent => l10n.skipPaceNone,
      final SkipPace p when p.coversEverything => l10n.skipPaceAll,
      final SkipPace p when p.isDaily => l10n.skipPaceDaily(p.lessonsPerDay),
      final SkipPace p when p.isNearlyDaily => l10n.skipPaceNearlyDaily,
      final SkipPace p => l10n.skipPaceEvery(p.daysPerLesson),
    };

    return UProfileCard(
      icon: UIcons.today,
      title: l10n.skipPaceTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            headline,
            style: UText.title2.copyWith(
              color: pace.isSpent ? UColor.danger : UColor.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.skipPaceUntilSemester(date),
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
          ),
          const SizedBox(height: USpace.s16),
          // What the rate is spread over. Said plainly, because a rate with
          // no denominator on screen is a number nobody can check.
          Text(
            l10n.skipPaceWindow(pace.lessons, pace.days),
            style: UText.footnote.copyWith(color: UColor.textTertiary),
          ),
          if (!pace.isSpent && !pace.coversEverything) ...<Widget>[
            const SizedBox(height: USpace.s4),
            Text(
              l10n.skipPaceHint,
              style: UText.footnote.copyWith(color: UColor.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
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
