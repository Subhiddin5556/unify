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
    // Every number here is the portal's own. The absences are what its own
    // register marked, and what they are counted against is either the limit
    // it states or the lessons it has published — never a figure this app
    // supplies, because a student reading "12 / 36" cannot tell which half of
    // it somebody made up.
    final CourseAttendance overall = overallAttendance(data.subjects);
    final int? limit = data.absenceLimit;
    final double used = data.absenceHours?.toDouble() ?? overall.absences;

    return UProfileCard(
      icon: UIcons.attendance,
      title: l10n.attendanceHeading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (limit != null)
            // The portal states a limit, so this is how close they are to it,
            // and that is worth colouring and warning about.
            _AgainstLimit(
              used: used,
              limit: limit,
              title: data.absenceHours != null
                  ? l10n.absenceHoursTitle
                  : l10n.absencesTitle,
              l10n: l10n,
            )
          else
            // It states none, so this is the plain fact: lessons missed, of
            // the lessons there are. No zones and no warning — a threshold
            // here would be this app's invention, and a warning a student
            // cannot check against the portal is worse than no warning.
            _OfTheSemester(overall: overall, used: used, l10n: l10n),
          // The number is only ever half the question. The other half is
          // *which ones*, and the register has it on every lesson already.
          _WhichLessons(l10n: l10n),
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
    required this.l10n,
    required this.title,
  });

  /// May exceed [limit]: someone over it needs to see by how much.
  final double used;
  final int limit;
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

/// The way into the list of missed lessons.
///
/// Amber, this app's accent, rather than the blue that means *next* on every
/// lesson row — this is not a lesson and it is not coming up.
///
/// A row rather than a button, and at the foot of the card rather than on the
/// figure itself: the figure is a fact to read, and a number that depresses
/// under a finger reads as a control. Tapping anywhere along the row opens the
/// list, which is the whole card's worth of touch target.
class _WhichLessons extends StatelessWidget {
  const _WhichLessons({required this.l10n});

  final L l10n;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: USpace.s16),
    child: UPressable(
      onTap: () => openAbsences(context),
      haptic: UPressHaptic.selection,
      semanticLabel: l10n.absencesOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: USpace.s8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.absencesOpen,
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

/// Lessons missed, out of the lessons the portal has published.
///
/// Both numbers are `attendance_summary`'s own: the register's count of
/// absences, and its count of lessons. The app supplies the words and nothing
/// else. One number and only one — a percentage beside it was a second way of
/// saying the same thing, and two numbers invite comparison rather than
/// answering the question.
class _OfTheSemester extends StatelessWidget {
  const _OfTheSemester({
    required this.overall,
    required this.used,
    required this.l10n,
  });

  final CourseAttendance overall;
  final double used;
  final L l10n;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Text(
              l10n.absencesLessonsLabel,
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
            ),
          ),
          const SizedBox(width: USpace.s12),
          Text(
            l10n.absencesOfLessons(formatAbsences(used), overall.total),
            style: UText.title2.tabular,
          ),
        ],
      ),
      if (overall.total > 0) ...<Widget>[
        const SizedBox(height: USpace.s12),
        UAbsenceBar(used: used, limit: overall.total, tone: UColor.now),
      ],
    ],
  );
}
