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
/// **Absences, not attendance.** The number that matters is the one a student
/// is penalised on: how much they have missed out of the 36 they are allowed,
/// not how much they have turned up to. It runs green while there is room,
/// amber past half, red past three quarters — because "12" means nothing
/// without knowing which of those it is — and it keeps counting past the limit
/// rather than stopping at it: 38 / 36 is the number someone in that position
/// needs to see.
///
/// The portal's own web profile counts this in *hours*, and sends neither the
/// hours nor the limit. So the count is absences in lessons, against the
/// university's stated limit, until `absence_hours` and `absence_limit` arrive
/// on the schedule reply — at which point the same card shows them with no
/// further change.
class AttendanceCard extends StatelessWidget {
  const AttendanceCard({super.key, required this.data, required this.l10n});

  final TimetableData data;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final int? hours = data.absenceHours;
    final int limit = data.absenceLimit ?? kDefaultAbsenceLimit;

    return UProfileCard(
      icon: UIcons.attendance,
      title: l10n.attendanceHeading,
      child: hours != null
          // What the portal counts, once it sends it.
          ? _AgainstLimit(
              used: hours.toDouble(),
              limit: limit,
              title: l10n.absenceHoursTitle,
              l10n: l10n,
            )
          : _AgainstMarked(
              subjects: data.subjects,
              limit: limit,
              l10n: l10n,
            ),
    );
  }
}

/// Absences against the limit.
class _AgainstLimit extends StatelessWidget {
  const _AgainstLimit({
    required this.used,
    required this.limit,
    required this.l10n,
    required this.title,
    this.footnote,
  });

  /// May exceed [limit]: someone over it needs to see by how much.
  final double used;
  final int limit;
  final L l10n;
  final String title;
  final Widget? footnote;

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
                style: UText.subheadline.copyWith(
                  color: UColor.textSecondary,
                ),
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
        if (footnote != null) ...<Widget>[
          const SizedBox(height: USpace.s12),
          footnote!,
        ],
        if (standing.needsSaying) ...<Widget>[
          const SizedBox(height: USpace.s12),
          UCardWarning(
            critical: standing == AbsenceStanding.critical,
            text: standing == AbsenceStanding.critical
                ? l10n.absenceBarred
                : l10n.absenceWatch,
          ),
        ],
      ],
    );
  }
}

/// 12, and 12.5 only when a late arrival is worth half an absence.
String formatAbsences(double value) => value == value.roundToDouble()
    ? value.round().toString()
    : value.toStringAsFixed(1);

/// Absences counted from the register, until the portal sends its own figure.
class _AgainstMarked extends StatelessWidget {
  const _AgainstMarked({
    required this.subjects,
    required this.limit,
    required this.l10n,
  });

  final List<CourseAttendance> subjects;
  final int limit;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final CourseAttendance all = overallAttendance(subjects);
    final int? percent = all.percent;

    return _AgainstLimit(
      used: all.absences,
      limit: limit,
      title: l10n.absencesTitle,
      l10n: l10n,
      // The rate is still worth a line — it is the number the registry's own
      // percentage is trying to be — but it is no longer the headline.
      footnote: Row(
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
    );
  }
}
