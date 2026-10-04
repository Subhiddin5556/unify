import 'package:flutter/widgets.dart';

import '../../domain/academic_period.dart';
import '../../l10n/app_localizations.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';
import 'chips.dart';

/// What the academic year says about today, when it says anything.
///
/// The university publishes one table a year — orientation, teaching weeks, two
/// midterm checkpoints, the exam session, the wrap-up, the break — and until
/// now the app knew only that a semester had a start and an end. A student
/// could not learn from it that midterms begin on Monday.
///
/// It is deliberately quiet. An ordinary teaching week in the middle of term
/// gets nothing at all: a card that is always there is furniture, and furniture
/// stops being read. It appears for a midterm or exam session within a
/// fortnight, while one is running, and during a break — where an empty
/// timetable would otherwise look like a bug.
class UPeriodCard extends StatelessWidget {
  const UPeriodCard({super.key, required this.notice});

  final PeriodNotice notice;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final bool urgent = notice.isNow || notice.daysAway <= 3;
    // Amber is now, blue is next — the same rule the lesson rows follow.
    final Color accent = urgent ? UColor.now : UColor.next;

    return USurface(
      padding: const EdgeInsets.all(USpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          UEyebrow(_eyebrow(l10n), color: accent),
          const SizedBox(height: USpace.s4),
          Text(notice.period.name, style: UText.title3),
          const SizedBox(height: USpace.s4),
          Text(
            _body(l10n),
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
          ),
        ],
      ),
    );
  }

  String _eyebrow(L l10n) {
    if (notice.isNow) {
      final int? week = notice.week;
      final int? weeks = notice.weeks;
      return week != null && weeks != null
          ? l10n.periodNowWeek(week, weeks)
          : l10n.periodNow;
    }
    return switch (notice.daysAway) {
      0 => l10n.periodStartsToday,
      1 => l10n.periodStartsTomorrow,
      final int days => l10n.periodStartsInDays(days),
    };
  }

  String _body(L l10n) => switch (notice.period.kind) {
    PeriodKind.breakTime || PeriodKind.review => l10n.periodBreakBody,
    _ => l10n.periodPrepare,
  };
}
