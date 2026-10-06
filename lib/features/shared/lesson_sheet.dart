import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../design/components/chips.dart';
import '../../design/components/sheet.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';

/// Everything about one lesson on one date.
Future<void> showLessonSheet(BuildContext context, ResolvedLesson lesson) =>
    showUSheet<void>(
      context,
      builder: (BuildContext context) => _LessonSheetBody(lesson: lesson),
    );

class _LessonSheetBody extends StatelessWidget {
  const _LessonSheetBody({required this.lesson});

  final ResolvedLesson lesson;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final Color subjectColor = UColor.forSubject(lesson.subject);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              // The subject's colour, as a 6px dot. Never as a background.
              SizedBox(
                width: 6,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: subjectColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: USpace.s8),
              Expanded(
                child: Text(
                  lesson.subject,
                  style: UText.title2.copyWith(
                    decoration: lesson.isCancelled
                        ? TextDecoration.lineThrough
                        : null,
                    decorationColor: UColor.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: USpace.s12),
          Wrap(
            spacing: USpace.s8,
            runSpacing: USpace.s8,
            children: <Widget>[
              UChip(label: l10n.lessonType(lesson.type), color: UColor.next),
              if (lesson.isCancelled)
                UChip(label: l10n.lessonCancelled, tone: UChipTone.danger),
              if (lesson.isExtra) UChip(label: l10n.lessonExtra),
            ],
          ),
          const SizedBox(height: USpace.s20),
          _Row(
            label: l10n.labelTime,
            value: l10n.timeRange(
              lesson.start.format(),
              lesson.end.format(),
            ),
            tabular: true,
          ),
          _Row(
            label: DateFormat('EEEE, d MMMM', locale).format(lesson.date),
            value: '',
          ),
          if (lesson.room != null && lesson.room!.isNotEmpty)
            _Row(label: l10n.labelRoom, value: lesson.room!, tabular: true),
          if (lesson.building != null && lesson.building!.isNotEmpty)
            _Row(label: l10n.labelBuilding, value: lesson.building!),
          if (lesson.teacher != null && lesson.teacher!.isNotEmpty)
            _Row(label: l10n.labelTeacher, value: lesson.teacher!),
          if (lesson.notes != null && lesson.notes!.isNotEmpty)
            _Row(label: l10n.labelNotes, value: lesson.notes!),
          // The chip on the row says "Optional"; this says what that means,
          // because "optional" on a timetable is worth being unambiguous about.
          if (lesson.isRecitation) ...<Widget>[
            const SizedBox(height: USpace.s12),
            Text(
              l10n.lessonOptionalBody,
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
            ),
          ],
          if (lesson.hasChange) ...<Widget>[
            const SizedBox(height: USpace.s20),
            Text(
              l10n.labelChange,
              style: UText.footnote.copyWith(color: UColor.textSecondary),
            ),
            const SizedBox(height: USpace.s8),
            Wrap(
              spacing: USpace.s8,
              runSpacing: USpace.s8,
              children: <Widget>[
                if (lesson.previousStart != null || lesson.previousEnd != null)
                  UChip(
                    label: l10n.changeArrow(
                      l10n.timeRange(
                        (lesson.previousStart ?? lesson.start).format(),
                        (lesson.previousEnd ?? lesson.end).format(),
                      ),
                      l10n.timeRange(
                        lesson.start.format(),
                        lesson.end.format(),
                      ),
                    ),
                    tabularFigures: true,
                  ),
                if (lesson.previousRoom != null)
                  UChip(
                    label: l10n.changeArrow(
                      lesson.previousRoom!,
                      lesson.room ?? '—',
                    ),
                    tabularFigures: true,
                  ),
                if (lesson.previousTeacher != null)
                  UChip(
                    label: l10n.changeArrow(
                      lesson.previousTeacher!,
                      lesson.teacher ?? '—',
                    ),
                  ),
              ],
            ),
            if (lesson.note != null && lesson.note!.isNotEmpty) ...<Widget>[
              const SizedBox(height: USpace.s12),
              Text(
                lesson.note!,
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.tabular = false});

  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final TextStyle valueStyle = tabular
        ? UText.body.tabular
        : UText.body;
    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: UText.body.copyWith(color: UColor.textSecondary),
            ),
          ),
          Expanded(child: Text(value, style: valueStyle)),
        ],
      ),
    );
  }
}
