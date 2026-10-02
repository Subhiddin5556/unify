import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../tokens.dart';
import '../typography.dart';

/// The iOS large-title pattern: a large left-aligned title that scrolls away and
/// hands over to a small centred one in a blurred bar.
///
/// Both titles are always in the tree, cross-fading against scroll position, so
/// there is no pop at the handover.
class ULargeTitleScaffold extends StatelessWidget {
  const ULargeTitleScaffold({
    super.key,
    required this.title,
    required this.slivers,
    this.eyebrow,
    this.trailing,
    this.background,
    this.onTitleLongPress,
  });

  final String title;

  /// Sits above the large title — the date on Today, for instance.
  final Widget? eyebrow;

  /// A single action, at the top right.
  final Widget? trailing;

  final List<Widget> slivers;

  /// Painted behind the header. The ambient glow on Today.
  final Widget? background;

  /// Demo mode hangs time travel off the Today title.
  final VoidCallback? onTitleLongPress;

  static const double barHeight = 44;
  static const double _largeTitleBlock = 52;

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    return Stack(
      children: <Widget>[
        if (background != null)
          Positioned(top: 0, left: 0, right: 0, child: background!),
        CustomScrollView(
          slivers: <Widget>[
            SliverPersistentHeader(
              pinned: true,
              delegate: _LargeTitleDelegate(
                title: title,
                eyebrow: eyebrow,
                trailing: trailing,
                topInset: topInset,
                onTitleLongPress: onTitleLongPress,
                reduceMotion: reduceMotion(context),
              ),
            ),
            ...slivers,
          ],
        ),
      ],
    );
  }

  static double maxHeaderExtent(double topInset, bool hasEyebrow) =>
      topInset + barHeight + _largeTitleBlock + (hasEyebrow ? 20 : 0);
}

class _LargeTitleDelegate extends SliverPersistentHeaderDelegate {
  _LargeTitleDelegate({
    required this.title,
    required this.eyebrow,
    required this.trailing,
    required this.topInset,
    required this.onTitleLongPress,
    required this.reduceMotion,
  });

  final String title;
  final Widget? eyebrow;
  final Widget? trailing;
  final double topInset;
  final VoidCallback? onTitleLongPress;
  final bool reduceMotion;

  @override
  double get minExtent => topInset + ULargeTitleScaffold.barHeight;

  @override
  double get maxExtent => ULargeTitleScaffold.maxHeaderExtent(
    topInset,
    eyebrow != null,
  );

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final double range = math.max(maxExtent - minExtent, 1);
    // 0 while fully expanded, 1 once fully collapsed.
    final double t = (shrinkOffset / range).clamp(0.0, 1.0);

    // The small title only appears at the very end, so the two never overlap.
    final double smallTitleOpacity = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
    final double largeTitleOpacity = (1 - t * 1.6).clamp(0.0, 1.0);

    final Widget bar = SizedBox(
      height: ULargeTitleScaffold.barHeight,
      child: Stack(
        children: <Widget>[
          Center(
            child: Opacity(
              opacity: smallTitleOpacity,
              child: Text(
                title,
                style: UText.headline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (trailing != null)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: USpace.screenX),
                child: trailing,
              ),
            ),
        ],
      ),
    );

    final Widget largeTitle = Opacity(
      opacity: largeTitleOpacity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: USpace.screenX),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            if (eyebrow != null) ...<Widget>[
              eyebrow!,
              const SizedBox(height: USpace.s4),
            ],
            GestureDetector(
              onLongPress: onTitleLongPress,
              child: Text(
                title,
                style: UText.largeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: USpace.s8),
          ],
        ),
      ),
    );

    final Widget content = Column(
      children: <Widget>[
        SizedBox(height: topInset),
        bar,
        // Collapses to nothing as the header shrinks.
        Expanded(child: ClipRect(child: OverflowBox(
          alignment: Alignment.bottomLeft,
          minHeight: 0,
          maxHeight: double.infinity,
          child: largeTitle,
        ))),
      ],
    );

    // The collapsed bar is one of the three places blur is allowed, and it only
    // switches on once the bar has actually taken over.
    final bool blurred = smallTitleOpacity > 0 && !reduceMotion;
    final Widget painted = DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF000000).withValues(alpha: 0.72 * t),
        border: Border(
          bottom: BorderSide(
            color: UColor.hairline.withValues(
              alpha: UColor.hairline.a * smallTitleOpacity,
            ),
          ),
        ),
      ),
      child: content,
    );

    if (!blurred) {
      return painted;
    }
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: UBlur.sigma * smallTitleOpacity,
          sigmaY: UBlur.sigma * smallTitleOpacity,
        ),
        child: painted,
      ),
    );
  }

  @override
  bool shouldRebuild(_LargeTitleDelegate old) =>
      old.title != title ||
      old.topInset != topInset ||
      old.eyebrow != eyebrow ||
      old.trailing != trailing ||
      old.reduceMotion != reduceMotion;
}
