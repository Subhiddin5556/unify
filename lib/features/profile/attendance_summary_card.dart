import 'package:flutter/widgets.dart';

import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// One number for the whole semester, and a warning under it when it has
/// earned one.
///
/// Per-subject attendance used to be here as a card each. It is gone: eight
/// cards of percentages is a wall of numbers nobody reads, and the question a
/// student actually has — "am I all right" — has one answer.
///
/// The figure is `present ÷ (present + absent + late)`, summed across every
/// subject. `not_marked` is excluded from the denominator, which is the whole
/// point: the portal's own `present_pct` divides by the entire semester, so a
/// student six weeks in is told 18% and panics about nothing.
class AttendanceSummaryCard extends StatelessWidget {
  const AttendanceSummaryCard({
    super.key,
    required this.subjects,
    required this.l10n,
  });

  final List<CourseAttendance> subjects;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final CourseAttendance all = overallAttendance(subjects);
    final int? percent = all.percent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: ShapeDecoration(
            color: UColor.surface,
            shape: USquircle.border(URadius.card),
          ),
          child: Padding(
            padding: const EdgeInsets.all(USpace.s20),
            child: Column(
              children: <Widget>[
                Text(
                  percent == null ? '—' : '$percent%',
                  style: UText.largeTitle.tabular,
                ),
                const SizedBox(height: USpace.s4),
                Text(
                  l10n.attendanceOverall2,
                  style: UText.subheadline.copyWith(
                    color: UColor.textSecondary,
                  ),
                ),
                if (percent != null) ...<Widget>[
                  const SizedBox(height: USpace.s8),
                  Text(
                    l10n.attendanceOfExpected(all.attended, all.expected),
                    style: UText.footnote.copyWith(
                      color: UColor.textTertiary,
                    ),
                  ),
                ] else ...<Widget>[
                  const SizedBox(height: USpace.s8),
                  Text(
                    l10n.attendanceNothingYet,
                    style: UText.footnote.copyWith(
                      color: UColor.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (all.standing.needsSaying) ...<Widget>[
          const SizedBox(height: USpace.s12),
          _Warning(standing: all.standing, l10n: l10n),
        ],
      ],
    );
  }
}

/// The one place in the app where a colour means something other than now,
/// next, or a destructive action.
///
/// Readme §4.1 keeps `danger` for "Cancelled" and for destructive buttons, and
/// gives amber one job. This bends both, deliberately: being barred from an
/// exam session is the most consequential thing the app can know about a
/// student, and saying it in grey would be the design system winning an
/// argument against the person using it. Written down in DECISIONS.md as an
/// exception rather than left as a surprise.
///
/// It is tinted, not filled — the brand colour at 14% behind its own text,
/// which is the chip treatment readme §4.2 already describes, so it reads as
/// part of the app rather than as an alert pasted on top.
class _Warning extends StatelessWidget {
  const _Warning({required this.standing, required this.l10n});

  final AttendanceStanding standing;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final bool critical = standing == AttendanceStanding.critical;
    final Color tone = critical ? UColor.danger : UColor.now;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tone.withValues(alpha: 0.14),
        shape: USquircle.border(URadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              critical
                  ? l10n.attendanceCriticalTitle
                  : l10n.attendanceLowTitle,
              style: UText.headline.copyWith(color: tone),
            ),
            if (critical) ...<Widget>[
              const SizedBox(height: USpace.s4),
              Text(
                l10n.attendanceCriticalBody,
                style: UText.subheadline.copyWith(
                  color: UColor.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
