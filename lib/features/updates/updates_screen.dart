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

/// One item in the feed.
///
/// An announcement *is* its body, so cutting it at three lines with an ellipsis
/// loses the message — and these cards were only tappable when they had a day
/// to open, which announcements never do. So a long announcement could not be
/// read at all. It expands in place now; the feed stays scannable and nothing
/// is hidden behind a screen that does not exist.
class _UpdateCard extends StatefulWidget {
  const _UpdateCard({required this.item, required this.now, this.onTap});

  final UpdateItem item;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  State<_UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends State<_UpdateCard> {
  static const int _titleLines = 2;
  static const int _bodyLines = 3;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final UpdateItem item = widget.item;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints outer) {
        final TextStyle titleStyle = UText.headline;
        final TextStyle bodyStyle = UText.subheadline.copyWith(
          color: UColor.textSecondary,
        );
        final TextStyle dateStyle = UText.caption1
            .copyWith(color: UColor.textTertiary)
            .tabular;
        final String date = _relativeDate(
          context,
          l10n,
          item.createdAt,
          widget.now,
        );

        // The width each piece of text actually gets, so "More" appears when
        // something really is cut and not otherwise. The title shares its row
        // with the unread dot and the date, so it gets less than the body.
        final double inner = outer.maxWidth - USpace.s16 * 2;
        final double dot = item.unread ? 6 + USpace.s8 : 0;
        final double dateWidth = _widthOf(context, date, dateStyle);
        final double titleWidth = inner - dot - USpace.s8 - dateWidth;

        // Either one being clipped is a reason to offer the rest. A long
        // message typed into the title was the case this missed first time
        // round: it stopped at two lines and an ellipsis with nothing to tap.
        final bool clipped =
            _overflows(context, item.title, titleStyle, titleWidth, _titleLines) ||
            (item.body.isNotEmpty &&
                _overflows(context, item.body, bodyStyle, inner, _bodyLines));

        return UPressable(
          // A card with a day still opens it. One without — an announcement —
          // grows instead, when there is more of it to show.
          onTap: widget.onTap ?? (clipped ? _toggle : null),
          haptic: UPressHaptic.selection,
          scale: 1,
          dim: 0.7,
          child: USurface(
            padding: const EdgeInsets.all(USpace.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (item.unread) ...<Widget>[
                      const Padding(
                        padding: EdgeInsets.only(top: 7),
                        child: SizedBox(
                          width: 6,
                          height: 6,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: UColor.next,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: USpace.s8),
                    ],
                    Expanded(
                      child: Text(
                        item.title,
                        style: titleStyle,
                        maxLines: _expanded ? null : _titleLines,
                        overflow: _expanded
                            ? TextOverflow.clip
                            : TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: USpace.s8),
                    Text(date, style: dateStyle),
                  ],
                ),
                if (item.body.isNotEmpty) ...<Widget>[
                  const SizedBox(height: USpace.s4),
                  Text(
                    item.body,
                    style: bodyStyle,
                    maxLines: _expanded ? null : _bodyLines,
                    overflow: _expanded
                        ? TextOverflow.clip
                        : TextOverflow.ellipsis,
                  ),
                ],
                if (clipped) ...<Widget>[
                  const SizedBox(height: USpace.s8),
                  Text(
                    _expanded ? l10n.actionLess : l10n.actionMore,
                    style: UText.footnote.copyWith(
                      color: UColor.next,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _toggle() => setState(() => _expanded = !_expanded);

  /// How wide [text] wants to be on one line.
  static double _widthOf(BuildContext context, String text, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// Would [text] be clipped at [maxLines] in [width]?
  ///
  /// Measured, not guessed from the length of the string: "More" must not
  /// appear under a message that is already whole, and must appear under one
  /// that only overflows at a larger text size.
  static bool _overflows(
    BuildContext context,
    String text,
    TextStyle style,
    double width,
    int maxLines,
  ) {
    if (!width.isFinite || width <= 0 || text.isEmpty) {
      return false;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      // From context rather than a constant: package:intl exports its own
      // TextDirection, which shadows Flutter's in this file.
      textDirection: Directionality.of(context),
      maxLines: maxLines,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final bool exceeded = painter.didExceedMaxLines;
    painter.dispose();
    return exceeded;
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
