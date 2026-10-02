import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/illustrations/illustrations.dart';
import '../../design/motion.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Announcements and timetable changes in one feed, newest first.
class UpdatesScreen extends ConsumerWidget {
  const UpdatesScreen({super.key, this.onOpenDay});

  /// Tapping a change opens that day.
  final ValueChanged<DateTime>? onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final List<UpdateItem> items =
        ref.watch(updatesProvider).value ?? const <UpdateItem>[];
    final DateTime now = ref.watch(nowProvider)();

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.tabUpdates,
        slivers: <Widget>[
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const UIllustration.moon(size: 80),
                    const SizedBox(height: USpace.s16),
                    Text(l10n.updatesEmpty, style: UText.title3),
                    const SizedBox(height: USpace.s4),
                    Text(
                      l10n.updatesEmptySub,
                      style: UText.subheadline.copyWith(
                        color: UColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                USpace.screenX,
                USpace.s8,
                USpace.screenX,
                USpace.s40 + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: USpace.s12),
                itemBuilder: (BuildContext context, int index) => UEnter(
                  index: index,
                  child: _UpdateCard(
                    item: items[index],
                    now: now,
                    onTap: items[index].date == null || onOpenDay == null
                        ? null
                        : () => onOpenDay!(items[index].date!),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.item, required this.now, this.onTap});

  final UpdateItem item;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return UPressable(
      onTap: onTap,
      haptic: UPressHaptic.selection,
      scale: 1,
      dim: 0.7,
      child: USurface(
        padding: const EdgeInsets.all(USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (item.unread) ...<Widget>[
                  const SizedBox(
                    width: 6,
                    height: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: UColor.next,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: USpace.s8),
                ],
                Expanded(
                  child: Text(
                    item.title,
                    style: UText.headline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: USpace.s8),
                Text(
                  _relativeDate(context, l10n, item.createdAt, now),
                  style: UText.caption1
                      .copyWith(color: UColor.textTertiary)
                      .tabular,
                ),
              ],
            ),
            if (item.body.isNotEmpty) ...<Widget>[
              const SizedBox(height: USpace.s4),
              Text(
                item.body,
                style: UText.subheadline.copyWith(
                  color: UColor.textSecondary,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _relativeDate(
    BuildContext context,
    L l10n,
    DateTime at,
    DateTime now,
  ) {
    final int days = Dates.between(at, now);
    if (days == 0) {
      return l10n.updatesToday;
    }
    if (days == 1) {
      return l10n.updatesYesterday;
    }
    final String locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat('d MMM', locale).format(at);
  }
}
