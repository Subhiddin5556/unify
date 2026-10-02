import 'package:flutter/widgets.dart';

import '../../design/illustrations/illustrations.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// What a day with no lessons says, and the picture it says it with.
///
/// Readme §4.6: short, warm and human. A free day is a pleasant fact, not an
/// error, so none of these read like something went wrong.
class DayEmptyState extends StatelessWidget {
  const DayEmptyState({super.key, required this.day, this.compact = false});

  final ResolvedDay day;

  /// Week shows these inline under the day, so it uses the smaller version.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final double size = compact ? 72 : 96;

    final (Widget illustration, String title, String? subtitle) = switch (day.state) {
      DayState.holiday => (
        UIllustration.pennant(size: size),
        day.holidayName ?? l10n.emptyHolidaySub,
        day.holidayName == null ? null : l10n.emptyHolidaySub,
      ),
      DayState.weekend => (
        UIllustration.moon(size: size),
        l10n.emptyWeekend,
        l10n.emptyWeekendSub,
      ),
      DayState.beforeSemester => (
        UIllustration.semesterAhead(size: size),
        l10n.emptyBeforeSemester,
        l10n.emptyBeforeSemesterSub,
      ),
      DayState.afterSemester => (
        UIllustration.semesterDone(size: size),
        l10n.emptyAfterSemester,
        l10n.emptyAfterSemesterSub,
      ),
      DayState.free || DayState.classes => (
        UIllustration.sun(size: size),
        l10n.emptyFreeDay,
        l10n.emptyFreeDaySub,
      ),
    };

    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? USpace.s24 : USpace.s40),
      child: Column(
        children: <Widget>[
          illustration,
          const SizedBox(height: USpace.s16),
          // Left-aligned text would look broken under a centred illustration,
          // so this is the one place centring is right.
          Text(title, style: compact ? UText.headline : UText.title3),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: USpace.s4),
            Text(
              subtitle,
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
