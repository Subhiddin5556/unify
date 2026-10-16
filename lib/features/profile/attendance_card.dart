import 'package:flutter/widgets.dart';

import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Attendance, per subject and overall.
///
/// Two numbers are shown for every subject, because they answer two different
/// questions and the portal only sends one of them usefully. The headline is
/// the share of the lessons someone actually took a decision about — a student
/// who has attended all seventeen of their marked Biotechnology lessons is at
/// 100%. The portal's own `present_pct` divides by every lesson of the
/// semester, including the ones that have not happened, so the same student is
/// reported at 18%; it is shown underneath, labelled, so the two can be
/// reconciled rather than one of them being a mystery.
class AttendanceSection extends StatelessWidget {
  const AttendanceSection({
    super.key,
    required this.subjects,
    required this.l10n,
  });

  final List<CourseAttendance> subjects;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final CourseAttendance all = overallAttendance(subjects);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: USpace.s16, bottom: USpace.s8),
          child: Text(
            l10n.attendanceHeading.toUpperCase(),
            style: UText.caption1.copyWith(
              color: UColor.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
        ),
        _Card(
          title: l10n.attendanceOverall,
          subject: all,
          l10n: l10n,
          footnote: l10n.attendanceAcross(subjects.length, all.marked),
        ),
        for (final CourseAttendance subject in subjects) ...<Widget>[
          const SizedBox(height: USpace.s12),
          _Card(
            title: subject.courseName,
            code: subject.courseCode,
            subject: subject,
            l10n: l10n,
          ),
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.subject,
    required this.l10n,
    this.code,
    this.footnote,
  });

  final String title;
  final String? code;
  final CourseAttendance subject;
  final L l10n;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final int? percent = subject.percent;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: UColor.surface,
        shape: USquircle.border(URadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (code != null)
                        Text(
                          code!,
                          style: UText.caption1
                              .copyWith(color: UColor.textTertiary)
                              .tabular,
                        ),
                      Text(
                        title,
                        style: UText.headline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: USpace.s12),
                Text(
                  percent == null ? '—' : '$percent%',
                  style: UText.title2.tabular,
                ),
              ],
            ),
            const SizedBox(height: USpace.s12),
            _Bar(subject: subject),
            const SizedBox(height: USpace.s12),
            Text(
              l10n.attendanceCounts(
                subject.present,
                subject.absent,
                subject.late,
                subject.excused,
              ),
              style: UText.footnote.copyWith(color: UColor.textSecondary),
            ),
            if (subject.notMarked > 0) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                l10n.attendanceUnmarkedOf(subject.notMarked, subject.total),
                style: UText.footnote.copyWith(color: UColor.textTertiary),
              ),
            ],
            if (footnote != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                footnote!,
                style: UText.footnote.copyWith(color: UColor.textTertiary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// How much of the subject is attended, missed, and not yet marked.
///
/// Three plain steps of the surface palette rather than three colours: readme
/// §4.1 gives amber and blue one meaning each, and keeps `danger` for Cancelled
/// and destructive actions — being marked absent is neither.
class _Bar extends StatelessWidget {
  const _Bar({required this.subject});

  final CourseAttendance subject;

  @override
  Widget build(BuildContext context) {
    final int total = subject.total == 0 ? 1 : subject.total;

    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Row(
          children: <Widget>[
            if (subject.attended > 0)
              Expanded(
                flex: subject.attended,
                child: const ColoredBox(color: UColor.textSecondary),
              ),
            if (subject.absent > 0)
              Expanded(
                flex: subject.absent,
                child: const ColoredBox(color: UColor.textTertiary),
              ),
            if (subject.excused > 0)
              Expanded(
                flex: subject.excused,
                child: const ColoredBox(color: UColor.surfaceHighest),
              ),
            Expanded(
              flex: total - subject.attended - subject.absent - subject.excused,
              child: const ColoredBox(color: UColor.surfaceRaised),
            ),
          ],
        ),
      ),
    );
  }
}
