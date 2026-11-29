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
    this.leading,
    this.background,
  });

  final String title;

  /// Sits above the large title — the date on Today, for instance.
  final Widget? eyebrow;

  /// A single action, at the top right.
  final Widget? trailing;

  /// A single action at the top left, which in practice means the way back off
  /// a pushed screen. Unlike [trailing] it stays put as the title collapses —
  /// a back arrow that fades out with the large title is a trap.
  final Widget? leading;

  final List<Widget> slivers;

  /// Painted behind the header. The ambient glow on Today.
  final Widget? background;

  static const double barHeight = 44;
  static const double _largeTitleBlock = 52;

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    // Measured before the header is laid out, because how tall the header is
    // depends on whether the title needs a second line — and nothing inside
    // a `SliverPersistentHeaderDelegate` can answer that: it is handed its
    // extent, it does not choose one.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final _TitleFit fit = _fitTitle(context, constraints.maxWidth);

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
                    leading: leading,
                    topInset: topInset,
                    fit: fit,
                    reduceMotion: reduceMotion(context),
                  ),
                ),
                ...slivers,
              ],
            ),
          ],
        );
      },
    );
  }

  /// How many lines the title takes and at what size, measured **once**.
  ///
  /// Here rather than where the title is drawn, and that is the whole point:
  /// the title is drawn by a `SliverPersistentHeaderDelegate`, whose `build`
  /// runs on every frame of every scroll. Laying out a `TextPainter` in
  /// there measured the same unchanged string sixty times a second for as
  /// long as a finger was moving. This runs when the constraints change,
  /// which on a phone means once.
  ///
  /// Nearly every screen here is called "Today" or "Grades" and takes one
  /// line at full size. A course screen is called "Mathematical analysis
  /// (Calculus)", which needs two, and occasionally "Fundamentals of
  /// Biotechnology and Genetic Engineering", which needs two and a smaller
  /// size as well.
  ///
  /// [_oneLineFloor] is where the first judgement sits — shrink the type
  /// down to it, and past it take a second line instead — and [_floor] is
  /// where the second one does.
  _TitleFit _fitTitle(BuildContext context, double maxWidth) {
    final double width = maxWidth - USpace.screenX * 2;
    if (width <= 0) {
      return const _TitleFit(lines: 1, scale: 1);
    }

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextDirection direction = Directionality.of(context);

    TextPainter paint(int maxLines) => TextPainter(
      text: TextSpan(text: title, style: UText.largeTitle),
      maxLines: maxLines,
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: maxLines > 1 ? width : double.infinity);

    final TextPainter one = paint(1);
    final double needed = one.width;
    one.dispose();

    if (needed <= width) {
      return const _TitleFit(lines: 1, scale: 1);
    }
    // Within a fifth of fitting: the ratio it overflows by is the ratio to
    // shrink it by, because type scales linearly in width.
    if (needed <= width / _oneLineFloor) {
      return _TitleFit(lines: 1, scale: width / needed);
    }

    final TextPainter two = paint(2);
    final bool overflows = two.didExceedMaxLines;
    two.dispose();
    return _TitleFit(lines: 2, scale: overflows ? _floor : 1);
  }

  /// How far the type may be shrunk before a second line is the better
  /// answer. 34pt down to 27pt.
  static const double _oneLineFloor = 0.8;

  /// And as small as it may get on two lines: 34pt down to 21pt, which is
  /// still unmistakably the heading of the page. Past that it ellipsises,
  /// because something has to.
  static const double _floor = 0.62;

  static double maxHeaderExtent(
    double topInset,
    bool hasEyebrow, [
    int titleLines = 1,
  ]) =>
      topInset +
      barHeight +
      _largeTitleBlock +
      (titleLines > 1 ? _secondLine : 0) +
      (hasEyebrow ? 20 : 0);

  /// What a second line of title costs the header.
  static const double _secondLine = 34;
}

class _LargeTitleDelegate extends SliverPersistentHeaderDelegate {
  _LargeTitleDelegate({
    required this.title,
    required this.eyebrow,
    required this.trailing,
    required this.leading,
    required this.topInset,
    required this.fit,
    required this.reduceMotion,
  });

  final String title;
  final Widget? eyebrow;
  final Widget? trailing;
  final Widget? leading;
  final double topInset;

  /// How many lines the title takes and at what size, measured once by the
  /// scaffold rather than on every frame of every scroll.
  final _TitleFit fit;

  final bool reduceMotion;

  @override
  double get minExtent => topInset + ULargeTitleScaffold.barHeight;

  @override
  double get maxExtent =>
      ULargeTitleScaffold.maxHeaderExtent(topInset, eyebrow != null, fit.lines);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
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
          if (leading != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                // Less than the screen margin: the icon inside carries its own
                // padding out to a 48dp target, and the glyph should line up
                // with the title under it rather than the box around it.
                padding: const EdgeInsets.only(left: USpace.s8),
                child: leading,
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
            Text(
              title,
              style: fit.scale >= 1
                  ? UText.largeTitle
                  : UText.largeTitle.copyWith(
                      fontSize: UText.largeTitle.fontSize! * fit.scale,
                    ),
              maxLines: fit.lines,
              overflow: TextOverflow.ellipsis,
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
        Expanded(
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.bottomLeft,
              minHeight: 0,
              maxHeight: double.infinity,
              child: largeTitle,
            ),
          ),
        ),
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
      old.fit != fit ||
      old.topInset != topInset ||
      old.eyebrow != eyebrow ||
      old.trailing != trailing ||
      old.leading != leading ||
      old.reduceMotion != reduceMotion;
}

/// What the scaffold measured: how many lines the title takes, and how far
/// the type had to give way to fit them.
///
/// A large title is one line by the pattern it comes from, and one line at
/// 34pt holds about twenty characters on a phone. Most screens here are
/// called "Today" or "Grades" and never notice. A course screen is called
/// "Mathematical analysis (Calculus)", and it arrived as "Mathematical
/// analys…" — the title of the screen a student had just opened, with the
/// part that told them which course they were looking at missing.
@immutable
class _TitleFit {
  const _TitleFit({required this.lines, required this.scale});

  final int lines;

  /// A share of [UText.largeTitle]'s size: 1 for anything that fits as it is.
  final double scale;

  @override
  bool operator ==(Object other) =>
      other is _TitleFit && other.lines == lines && other.scale == scale;

  @override
  int get hashCode => Object.hash(lines, scale);
}
