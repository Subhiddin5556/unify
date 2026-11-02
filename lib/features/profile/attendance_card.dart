import 'package:flutter/widgets.dart';

import '../../design/components/pressable.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import 'absences_screen.dart';
import 'profile_cards.dart';
import 'skip_calculator_screen.dart';

/// How much of the semester has been missed, against what is allowed.
///
/// **Absences, not attendance.** The number that matters is the one a student
/// is penalised on: how much they have missed out of what they are allowed,
/// not how much they have turned up to. It runs green while there is room,
/// amber past half, red past three quarters — because "30" means nothing
/// without knowing which of those it is — and it keeps counting past the limit
/// rather than stopping at it: 50 / 48 is the number someone in that position
/// needs to see.
///
/// The limit is the portal's own figure wherever it sends one, under any of
/// the spellings `PortalDetailsParse.limitFields` lists, on either of the two
/// calls that return JSON. It sends none today, so
/// `TimetableData.statedAbsenceLimit` stands in — the university's stated
/// allowance, settable per build rather than written into the domain — and a
/// footnote says which of the two is on screen, because they are not equally
/// trustworthy. The count itself is absences in lessons, which is absences in
/// academic hours: the portal's lessons are 50 minutes each, one hour apiece
/// (`docs/portal-api.md`).
///
/// Two ways out of the card, and they are different questions: *which lessons*
/// opens the register, and *how many can I miss* opens the calculator. A
/// student at 30 asks the first when they think the number is wrong and the
/// second when they believe it.
class AttendanceCard extends StatelessWidget {
  const AttendanceCard({super.key, required this.data, required this.l10n});

  final TimetableData data;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    // The absences are the portal's own — what its register marked. What they
    // are counted against is the portal's limit when it sends one, and the
    // university's stated allowance when it does not, which is what a student
    // is actually judged on. See `TimetableData.statedAbsenceLimit`.
    final CourseAttendance overall = overallAttendance(data.subjects);
    final int limit = data.effectiveAbsenceLimit;
    final double used = data.absenceHours?.toDouble() ?? overall.absences;

    return UProfileCard(
      icon: UIcons.attendance,
      title: l10n.attendanceHeading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // How close they are to the limit, which is worth colouring and
          // worth warning about: "30" on its own says nothing, and "30 / 48"
          // says the only thing that matters.
          _AgainstLimit(
            used: used,
            limit: limit,
            fromPortal: data.absenceLimitIsFromPortal,
            title: data.absenceHours != null
                ? l10n.absenceHoursTitle
                : l10n.absencesTitle,
            l10n: l10n,
          ),
          // The number is only ever half the question. The other half is
          // *which ones*, and the register has it on every lesson already.
          _Opens(
            label: l10n.absencesOpen,
            onTap: () => openAbsences(context),
          ),
          // And the question after that one, which is the only one a student
          // can still act on: what the rest of the allowance buys.
          _Opens(
            label: l10n.skipOpen,
            onTap: () => openSkipCalculator(context),
          ),
        ],
      ),
    );
  }
}

/// Absences against the limit.
class _AgainstLimit extends StatelessWidget {
  const _AgainstLimit({
    required this.used,
    required this.limit,
    required this.fromPortal,
    required this.l10n,
    required this.title,
  });

  /// May exceed [limit]: someone over it needs to see by how much.
  final double used;
  final int limit;

  /// Whether [limit] is the portal's own number rather than the stated one.
  final bool fromPortal;

  final L l10n;
  final String title;

  @override
  Widget build(BuildContext context) {
    final AbsenceStanding standing = AbsenceStanding.of(used, limit);
    final Color tone = switch (standing) {
      AbsenceStanding.safe => UColor.safe,
      AbsenceStanding.warning => UColor.now,
      AbsenceStanding.critical => UColor.danger,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
              ),
            ),
            const SizedBox(width: USpace.s12),
            Text(
              l10n.absenceOutOf(formatAbsences(used), limit),
              style: UText.title2.copyWith(color: tone).tabular,
            ),
          ],
        ),
        const SizedBox(height: USpace.s12),
        UAbsenceBar(used: used, limit: limit, tone: tone),
        // The warning first, against the bar it is about. Anything quieter
        // between the two would be something to read on the way to the thing
        // that matters.
        if (standing.needsSaying) ...<Widget>[
          const SizedBox(height: USpace.s12),
          UCardWarning(
            critical: standing == AbsenceStanding.critical,
            text: standing == AbsenceStanding.critical
                ? l10n.absenceBarred
                : l10n.absenceWatch,
          ),
        ],
        // Then where the denominator came from. One quiet line, because
        // "30 / 48" raises the question "48 of what, decided by whom" and the
        // card is the only place that can answer it — and the two possible
        // answers, the registry's own figure and the university's general
        // one, are not worth the same.
        const SizedBox(height: USpace.s8),
        Text(
          fromPortal ? l10n.skipLimitFromPortal : l10n.skipLimitStated,
          style: UText.footnote.copyWith(color: UColor.textTertiary),
        ),
      ],
    );
  }
}

/// One of the ways out of the card.
///
/// Amber, this app's accent, rather than the blue that means *next* on every
/// lesson row — neither of these is a lesson and neither is coming up.
///
/// A row rather than a button, and at the foot of the card rather than on the
/// figure itself: the figure is a fact to read, and a number that depresses
/// under a finger reads as a control. Tapping anywhere along the row opens the
/// screen, which is the whole card's worth of touch target.
class _Opens extends StatelessWidget {
  const _Opens({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: USpace.s12),
    child: UPressable(
      onTap: onTap,
      haptic: UPressHaptic.selection,
      semanticLabel: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: USpace.s8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: UText.body.copyWith(color: UColor.now),
              ),
            ),
            const Icon(UIcons.chevron, size: 18, color: UColor.now),
          ],
        ),
      ),
    ),
  );
}

/// 12, and 12.5 only when a late arrival is worth half an absence.
String formatAbsences(double value) => value == value.roundToDouble()
    ? value.round().toString()
    : value.toStringAsFixed(1);
