import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../design/components/pressable.dart';
import '../../design/components/sheet.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/dates.dart';
import '../../domain/local_time.dart';
import '../../domain/schedule_diff.dart';
import '../../l10n/app_localizations.dart';

/// "What changed · 2 changes to your timetable".
///
/// The portal cannot tell the app anything; the app works out that a class
/// moved by comparing one sync against the last. This is where that lands on
/// screen — one quiet card on Today, which goes away by itself once the days
/// it is about are over.
class ChangesCard extends StatelessWidget {
  const ChangesCard({super.key, required this.changes, this.onOpenDay});

  final List<ScheduleChange> changes;

  /// Tapping a change opens the day it happened on.
  final ValueChanged<DateTime>? onOpenDay;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return UPressable(
      onTap: () => _open(context),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: UColor.surface,
          shape: USquircle.border(URadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(USpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.changesTitle.toUpperCase(),
                style: UText.caption1.copyWith(
                  color: UColor.next,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: USpace.s8),
              Text(
                changes.length == 1
                    ? describeChange(changes.single, l10n)
                    : l10n.changesMany(changes.length),
                style: UText.headline,
              ),
              if (changes.length > 1) ...<Widget>[
                const SizedBox(height: USpace.s4),
                Text(
                  _dateRange(context),
                  style: UText.footnote.copyWith(color: UColor.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _dateRange(BuildContext context) {
    final DateTime first = changes.first.date;
    final DateTime last = changes.last.date;
    final String from = _formatDay(context, first);
    return Dates.sameDay(first, last)
        ? from
        : '$from – ${_formatDay(context, last)}';
  }

  void _open(BuildContext context) => showUSheet<void>(
    context,
    title: L.of(context).changesTitle,
    builder: (BuildContext sheetContext) => _ChangesList(
      changes: changes,
      onOpenDay: (DateTime date) {
        Navigator.of(sheetContext).pop();
        onOpenDay?.call(date);
      },
    ),
  );
}

class _ChangesList extends StatelessWidget {
  const _ChangesList({required this.changes, required this.onOpenDay});

  final List<ScheduleChange> changes;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.only(
        left: USpace.screenX,
        right: USpace.screenX,
        bottom: MediaQuery.paddingOf(context).bottom + USpace.s24,
      ),
      itemCount: changes.length,
      separatorBuilder: (BuildContext context, int _) =>
          const ColoredBox(color: UColor.hairline, child: SizedBox(height: 1)),
      itemBuilder: (BuildContext context, int index) {
        final ScheduleChange change = changes[index];
        return UPressable(
          onTap: () => onOpenDay(change.date),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: USpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  change.lesson.subject,
                  style: UText.headline.copyWith(
                    decoration: change.kind == ScheduleChangeKind.removed
                        ? TextDecoration.lineThrough
                        : null,
                    decorationColor: UColor.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_formatDay(context, change.date)} · '
                  '${change.lesson.start.format()}',
                  style: UText.footnote
                      .copyWith(color: UColor.textSecondary)
                      .tabular,
                ),
                const SizedBox(height: USpace.s4),
                Text(
                  describeChange(change, l10n),
                  style: UText.subheadline.copyWith(
                    color: UColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What happened, in a few words — shared with the notification, so the lock
/// screen and the sheet never word the same change differently.
String describeChange(ScheduleChange change, L l10n) {
  final String what = switch (change.kind) {
    ScheduleChangeKind.added => l10n.changeAdded,
    ScheduleChangeKind.removed => l10n.changeRemoved,
    ScheduleChangeKind.moved => _moved(change, l10n),
  };
  return change.lesson.subject == what
      ? what
      : '${change.lesson.subject} · $what';
}

String _moved(ScheduleChange change, L l10n) {
  final String? room = change.lesson.previousRoom;
  if (room != null) {
    return l10n.changeArrow(room, change.lesson.room ?? '—');
  }
  final LocalTime? was = change.lesson.previousStart;
  if (was != null) {
    return l10n.changeArrow(was.format(), change.lesson.start.format());
  }
  return l10n.changeMoved;
}

/// "Tue 21 October" — the same shape Today's subtitle uses.
String _formatDay(BuildContext context, DateTime date) => DateFormat(
  'EEE d MMMM',
  Localizations.localeOf(context).toLanguageTag(),
).format(date);
