import 'package:flutter/widgets.dart';

import '../../design/components/pressable.dart';
import '../../design/icons.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import 'profile_cards.dart';

/// The grade point average, as the registry computes it.
///
/// Both figures when the portal sends both, side by side; one if one. The
/// scale is always beside the number, because "3.72" out of 4 and out of 5 are
/// different pieces of news.
class GpaCard extends StatelessWidget {
  const GpaCard({super.key, required this.gpa, required this.l10n});

  final Gpa gpa;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final bool both = gpa.current != null && gpa.cumulative != null;

    return UProfileCard(
      icon: UIcons.gpa,
      title: l10n.gpaTitle,
      child: Row(
        children: <Widget>[
          if (gpa.current != null)
            Expanded(
              child: _Figure(
                value: gpa.current!,
                scale: gpa.scale,
                label: l10n.gpaCurrent,
                l10n: l10n,
              ),
            ),
          if (both)
            Container(width: 1, height: 56, color: UColor.hairline),
          if (gpa.cumulative != null)
            Expanded(
              child: _Figure(
                value: gpa.cumulative!,
                scale: gpa.scale,
                label: l10n.gpaCumulative,
                l10n: l10n,
              ),
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.value,
    required this.label,
    required this.l10n,
    this.scale,
  });

  final double value;
  final double? scale;
  final String label;
  final L l10n;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Text(formatMark(value), style: UText.largeTitle.tabular),
      if (scale != null)
        Text(
          l10n.gpaOutOf(formatMark(scale!)),
          style: UText.footnote.copyWith(color: UColor.textTertiary),
        ),
      const SizedBox(height: USpace.s4),
      Text(
        label,
        style: UText.subheadline.copyWith(color: UColor.textSecondary),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

/// One row per subject, and the breakdown behind it when the portal sends one.
class GradesCard extends StatelessWidget {
  const GradesCard({super.key, required this.grades, required this.l10n});

  final List<CourseGrades> grades;
  final L l10n;

  @override
  Widget build(BuildContext context) => UProfileCard(
    icon: UIcons.grades,
    title: l10n.gradesCardTitle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < grades.length; i++) ...<Widget>[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: USpace.s4),
              child: ColoredBox(
                color: UColor.hairline,
                child: SizedBox(height: 1, width: double.infinity),
              ),
            ),
          _SubjectRow(course: grades[i], l10n: l10n),
        ],
      ],
    ),
  );
}

class _SubjectRow extends StatefulWidget {
  const _SubjectRow({required this.course, required this.l10n});

  final CourseGrades course;
  final L l10n;

  @override
  State<_SubjectRow> createState() => _SubjectRowState();
}

class _SubjectRowState extends State<_SubjectRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final CourseGrades course = widget.course;
    final L l10n = widget.l10n;
    final bool expandable = course.hasBreakdown;

    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: USpace.s12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (course.courseCode != null)
                  Text(
                    course.courseCode!,
                    style: UText.caption1
                        .copyWith(color: UColor.textTertiary)
                        .tabular,
                  ),
                Text(
                  course.courseName,
                  style: UText.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: USpace.s12),
          Text(_mark(course, l10n), style: _markStyle(course)),
          if (expandable) ...<Widget>[
            const SizedBox(width: USpace.s8),
            Icon(
              _open ? UIcons.collapse : UIcons.expand,
              size: 16,
              color: UColor.textTertiary,
            ),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (expandable)
          UPressable(
            haptic: UPressHaptic.selection,
            onTap: () => setState(() => _open = !_open),
            child: row,
          )
        else
          row,
        AnimatedSize(
          duration: motionDuration(context),
          curve: UMotion.easeOut,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(bottom: USpace.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final GradeEntry entry in course.entries)
                        _EntryRow(entry: entry, l10n: l10n),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  /// The subject's own figure, exactly as the registry words it: a letter if
  /// there is one, otherwise the score with its scale.
  String _mark(CourseGrades course, L l10n) {
    if (!course.isMarked) {
      return l10n.gradesAwaited;
    }
    final String? letter = course.letter;
    if (letter != null && course.score == null) {
      return letter;
    }
    final String score = formatMark(course.score!);
    final String value = course.max == null
        ? score
        : l10n.gradesOutOf(score, formatMark(course.max!));
    return letter == null ? value : '$value · $letter';
  }

  /// Colour only where it earns itself.
  ///
  /// The request was green at 80 and above, yellow between 60 and 79, red
  /// below. Green belongs to the subject palette and amber means *now*, so a
  /// three-colour scale here would both repaint the app's vocabulary and turn
  /// a list of subjects into a scoreboard. A failing grade is the one fact
  /// worth a colour, and it gets `danger` — the same rule the register marks
  /// on a lesson row follow.
  TextStyle _markStyle(CourseGrades course) {
    final int? percent = course.percent;
    final bool failing = percent != null && percent < 60;
    return UText.headline
        .copyWith(color: failing ? UColor.danger : UColor.textPrimary)
        .tabular;
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.l10n});

  final GradeEntry entry;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final double? weight = entry.weight;

    return Padding(
      padding: const EdgeInsets.only(top: USpace.s8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  entry.title,
                  style: UText.subheadline.copyWith(
                    color: UColor.textSecondary,
                  ),
                ),
                if (weight != null)
                  Text(
                    l10n.gradesWeightShare((weight * 100).round()),
                    style: UText.caption1.copyWith(color: UColor.textTertiary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: USpace.s12),
          Text(
            _value(l10n),
            style: UText.subheadline
                .copyWith(color: UColor.textSecondary)
                .tabular,
          ),
        ],
      ),
    );
  }

  String _value(L l10n) {
    if (!entry.isMarked) {
      return l10n.gradesAwaited;
    }
    final String? letter = entry.letter;
    if (letter != null && entry.score == null) {
      return letter;
    }
    final String score = formatMark(entry.score!);
    return entry.max == null
        ? score
        : l10n.gradesOutOf(score, formatMark(entry.max!));
  }
}

/// 38 rather than 38.0, and 3.72 rather than 3.7200000000000002 — marks are
/// written the way a registry writes them.
String formatMark(double value) => value == value.roundToDouble()
    ? value.round().toString()
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
