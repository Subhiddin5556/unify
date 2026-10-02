import 'package:flutter/widgets.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../tokens.dart';
import '../typography.dart';
import 'chips.dart';
import 'pressable.dart';

/// One lesson in a day. The same row appears on Today, on Week and in the admin
/// editor, so a student is never shown two different versions of the same thing.
///
/// Layout: a tabular time column, the subject's 3px colour bar, then the subject
/// and its details. Past lessons fade to 40%; cancelled ones are struck through
/// and keep the admin's note.
class ULessonRow extends StatelessWidget {
  const ULessonRow({
    super.key,
    required this.lesson,
    this.onTap,
    this.onLongPress,
    this.isPast = false,
    this.showSubgroup = false,
  });

  final ResolvedLesson lesson;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Fades the row. Driven by the clock, so the caller decides when.
  final bool isPast;

  /// Adds a "Subgroup 1" chip. Students only ever see their own subgroup, so
  /// this is for the admin editor, where two identical lab rows would otherwise
  /// be indistinguishable.
  final bool showSubgroup;

  static const double _timeColumn = 46;
  static const double _barWidth = 3;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final Color subjectColor = UColor.forSubject(lesson.subject);
    final bool dimmed = isPast || lesson.isCancelled;

    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: USpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: _timeColumn,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(lesson.start.format(), style: _startStyle),
                const SizedBox(height: 2),
                Text(lesson.end.format(), style: _endStyle),
              ],
            ),
          ),
          const SizedBox(width: USpace.s12),
          // The subject's colour, used only here and as a dot — never as a
          // background and never as text.
          Container(
            width: _barWidth,
            height: 38,
            decoration: BoxDecoration(
              color: subjectColor,
              borderRadius: BorderRadius.circular(_barWidth / 2),
            ),
          ),
          const SizedBox(width: USpace.s12),
          Expanded(
            child: _Details(
              lesson: lesson,
              l10n: l10n,
              showSubgroup: showSubgroup,
            ),
          ),
        ],
      ),
    );

    final Widget content = dimmed
        ? Opacity(opacity: UColor.pastOpacity, child: row)
        : row;

    if (onTap == null && onLongPress == null) {
      return content;
    }
    return UPressable(
      onTap: onTap,
      onLongPress: onLongPress,
      haptic: UPressHaptic.selection,
      child: content,
    );
  }

  TextStyle get _startStyle => UText.subheadline
      .copyWith(fontWeight: FontWeight.w600, color: UColor.textPrimary)
      .tabular;

  TextStyle get _endStyle =>
      UText.footnote.copyWith(color: UColor.textTertiary).tabular;
}

class _Details extends StatelessWidget {
  const _Details({
    required this.lesson,
    required this.l10n,
    this.showSubgroup = false,
  });

  final ResolvedLesson lesson;
  final L l10n;
  final bool showSubgroup;

  @override
  Widget build(BuildContext context) {
    final List<Widget> changes = _changeChips(l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          lesson.subject,
          style: UText.headline.copyWith(
            decoration: lesson.isCancelled ? TextDecoration.lineThrough : null,
            decorationColor: UColor.textSecondary,
            decorationThickness: 1.5,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          _detailLine(l10n),
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (lesson.isCancelled ||
            lesson.isExtra ||
            changes.isNotEmpty ||
            (showSubgroup && lesson.subgroup != Subgroup.all)) ...<Widget>[
          const SizedBox(height: USpace.s8),
          Wrap(
            spacing: USpace.s8,
            runSpacing: USpace.s8,
            children: <Widget>[
              if (lesson.isCancelled)
                UChip(label: l10n.lessonCancelled, tone: UChipTone.danger),
              if (lesson.isExtra) UChip(label: l10n.lessonExtra),
              if (showSubgroup && lesson.subgroup != Subgroup.all)
                UChip(
                  label: l10n.subgroupNumbered(lesson.subgroup),
                  tone: UChipTone.neutral,
                ),
              ...changes,
            ],
          ),
        ],
        if (lesson.note != null && lesson.note!.isNotEmpty) ...<Widget>[
          const SizedBox(height: USpace.s8),
          Text(
            lesson.note!,
            style: UText.footnote.copyWith(color: UColor.textSecondary),
          ),
        ],
      ],
    );
  }

  /// "Room 204 · Lecture · Dr. Lee", skipping whatever isn't known.
  String _detailLine(L l10n) {
    final List<String> parts = <String>[
      if (lesson.room != null && lesson.room!.isNotEmpty)
        formatRoom(l10n, lesson.room!),
      l10n.lessonType(lesson.type),
      if (lesson.teacher != null && lesson.teacher!.isNotEmpty) lesson.teacher!,
    ];
    return parts.join(' · ');
  }

  /// Amber chips reading "old → new", one per thing the admin changed.
  List<Widget> _changeChips(L l10n) => <Widget>[
    if (lesson.timeChanged)
      UChip(
        label: l10n.changeArrow(
          l10n.timeRange(
            (lesson.previousStart ?? lesson.start).format(),
            (lesson.previousEnd ?? lesson.end).format(),
          ),
          l10n.timeRange(lesson.start.format(), lesson.end.format()),
        ),
        tabularFigures: true,
      ),
    if (lesson.previousRoom != null)
      UChip(
        label: l10n.changeArrow(lesson.previousRoom!, lesson.room ?? '—'),
        tabularFigures: true,
      ),
    if (lesson.previousTeacher != null)
      UChip(
        label: l10n.changeArrow(
          lesson.previousTeacher!,
          lesson.teacher ?? '—',
        ),
      ),
    if (lesson.previousSubject != null)
      UChip(
        label: l10n.changeArrow(lesson.previousSubject!, lesson.subject),
      ),
  ];
}

/// The quiet line between two lessons: "20 min break".
class UBreakRow extends StatelessWidget {
  const UBreakRow({super.key, required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      left: ULessonRow._timeColumn + USpace.s12,
      top: USpace.s4,
      bottom: USpace.s4,
    ),
    child: Row(
      children: <Widget>[
        Container(width: 3, height: 1, color: UColor.hairline),
        const SizedBox(width: USpace.s12),
        Text(
          L.of(context).breakMinutes(minutes),
          style: UText.footnote.copyWith(color: UColor.textTertiary),
        ),
      ],
    ),
  );
}

/// How a room is written out.
///
/// A bare number wants the word in front of it — "Room 204" — but a room that
/// already names itself does not: "Room Lab 3" and "Room Gym" are how nobody
/// speaks. So the prefix is added only for a single token containing a digit.
String formatRoom(L l10n, String room) {
  final String trimmed = room.trim();
  final bool isBareNumber =
      !trimmed.contains(' ') && trimmed.contains(RegExp('[0-9]'));
  return isBareNumber ? l10n.roomNumber(trimmed) : trimmed;
}
