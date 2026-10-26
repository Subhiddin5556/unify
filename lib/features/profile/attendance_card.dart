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
    final int? hours = data.absenceHours;
    final int limit = data.absenceLimit ?? kDefaultAbsenceLimit;

    return UProfileCard(
      icon: UIcons.attendance,
      title: l10n.attendanceHeading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (hours != null)
            // What the portal counts, once it sends it.
            _AgainstLimit(
              used: hours.toDouble(),
              limit: limit,
              title: l10n.absenceHoursTitle,
              l10n: l10n,
            )
          else
            _AgainstMarked(subjects: data.subjects, limit: limit, l10n: l10n),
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
                style: UText.body.copyWith(color: UColor.next),
              ),
            ),
            const Icon(UIcons.chevron, size: 18, color: UColor.next),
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
  Widget build(BuildContext context) => _AgainstLimit(
    // One number, and only one: a percentage beside it was a second way of
    // saying the same thing, and the two invite comparison rather than
    // answering the question.
    used: overallAttendance(subjects).absences,
    limit: limit,
    title: l10n.absencesTitle,
    l10n: l10n,
  );
}
