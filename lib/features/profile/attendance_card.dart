import 'package:flutter/widgets.dart';

import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import 'profile_cards.dart';

/// How much of the semester has been missed, against what is allowed.
///
/// The portal's own web profile counts this in *hours* against a stated limit —
/// "30 / 36" — and that is what this card shows the moment the API sends those
/// two numbers. It does not yet: `attendance_summary` counts lessons and names
/// no limit. So until then the same card counts classes missed out of classes
/// marked, which is the true version of the same fact, and says nothing about
/// a limit it has not been told.
class AttendanceCard extends StatelessWidget {
  const AttendanceCard({super.key, required this.data, required this.l10n});

  final TimetableData data;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final int? hours = data.absenceHours;
    final int? limit = data.absenceLimit;

    return UProfileCard(
      icon: UIcons.attendance,
      title: l10n.attendanceHeading,
      child: hours != null && limit != null && limit > 0
          ? _AgainstLimit(used: hours, limit: limit, l10n: l10n)
          : _AgainstMarked(subjects: data.subjects, l10n: l10n),
    );
  }
}

/// Hours used against the limit — the portal's own framing, once it sends it.
class _AgainstLimit extends StatelessWidget {
  const _AgainstLimit({
    required this.used,
    required this.limit,
    required this.l10n,
  });

  final int used;
  final int limit;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final double share = used / limit;
    final bool critical = share >= 0.9;
    final bool approaching = share >= 0.75;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.absenceHoursTitle,
                style: UText.subheadline.copyWith(
                  color: UColor.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: USpace.s12),
            Text(
              l10n.absenceOutOf(used, limit),
              style: UText.title2
                  .copyWith(
                    color: approaching ? UColor.danger : UColor.textPrimary,
                  )
                  .tabular,
            ),
          ],
        ),
        const SizedBox(height: USpace.s12),
        UAbsenceBar(used: used, limit: limit),
        if (approaching) ...<Widget>[
          const SizedBox(height: USpace.s12),
          UCardWarning(
            critical: critical,
            text: critical
                ? l10n.absenceAtLimit(used, limit)
                : l10n.absenceApproaching(limit),
          ),
        ],
      ],
    );
  }
}

/// Classes missed out of classes marked — what the app can say truthfully
/// today, in the same shape.
class _AgainstMarked extends StatelessWidget {
  const _AgainstMarked({required this.subjects, required this.l10n});

  final List<CourseAttendance> subjects;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final CourseAttendance all = overallAttendance(subjects);
    final int? percent = all.percent;
    final bool warn = all.standing.needsSaying;
    final bool critical = all.standing == AttendanceStanding.critical;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.absenceLessonsTitle,
                style: UText.subheadline.copyWith(
                  color: UColor.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: USpace.s12),
            Text(
              all.expected == 0
                  ? '—'
                  : l10n.absenceOfExpected(all.absent, all.expected),
              style: UText.title2
                  .copyWith(color: warn ? UColor.danger : UColor.textPrimary)
                  .tabular,
            ),
          ],
        ),
        const SizedBox(height: USpace.s12),
        // Missed against marked, so the bar fills the way the hours one will.
        UAbsenceBar(used: all.absent, limit: all.expected),
        const SizedBox(height: USpace.s12),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.attendanceOverall2,
                style: UText.footnote.copyWith(color: UColor.textTertiary),
              ),
            ),
            Text(
              percent == null ? l10n.attendanceNothingYet : '$percent%',
              style: UText.footnote
                  .copyWith(color: UColor.textSecondary)
                  .tabular,
            ),
          ],
        ),
        if (warn) ...<Widget>[
          const SizedBox(height: USpace.s12),
          UCardWarning(
            critical: critical,
            text: critical
                ? l10n.attendanceCriticalBody
                : l10n.attendanceLowTitle,
          ),
        ],
      ],
    );
  }
}
