import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../design/components/avatar.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/haptics.dart';
import '../../design/icons.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';

/// The student's photo at the top of Profile: a circle, with their name under
/// it, that shrinks into the bar as the screen scrolls.
///
/// **One picture throughout.** The photo does not fade out and hand over to a
/// second, smaller copy of itself — the same circle travels, shrinking from
/// 104 to 30 and moving up into the bar with the name beside it, where it
/// stays while the rest of the screen scrolls under it. There is no frame
/// holding two of anything.
///
/// It was a full-bleed picture across the top of the display for a version,
/// which is what Telegram does with a profile photo. A circle is what this app
/// did before and what it does again: the picture is of a student, not of a
/// place, and 350 pixels of face above two rows of text made Profile look like
/// a social profile rather than a university record. The travel into the bar
/// is the part worth keeping, and it is kept.
///
/// Tapping the circle opens the photo full screen.
///
/// **Most accounts have no photo.** The portal has one for some students and
/// not others, and a phone that has never been online has not fetched the one
/// it does have — so initials are a first-class state here rather than a
/// failure. [UAvatar] draws both, at any size, which is why this hands it a
/// size and nothing else.
class ProfilePhotoHeader extends StatelessWidget {
  const ProfilePhotoHeader({
    super.key,
    required this.name,
    this.subtitle,
    this.photo,
  });

  /// Under the circle, and beside it once the circle is in the bar.
  final String name;

  /// One quiet line under the name — the group, as the portal spells it. It
  /// has no room in a 44px bar, so it is the one thing here that fades.
  final String? subtitle;

  /// JPEG bytes from the portal. Null while they load, and null for good when
  /// there are none.
  final Uint8List? photo;

  /// The circle at rest.
  static const double expandedSize = 104;

  /// What it becomes in the bar.
  static const double collapsedSize = 30;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _PhotoHeaderDelegate(
      name: name,
      subtitle: subtitle,
      photo: photo,
      topInset: MediaQuery.paddingOf(context).top,
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      reduceMotion: reduceMotion(context),
    ),
  );
}

class _PhotoHeaderDelegate extends SliverPersistentHeaderDelegate {
  _PhotoHeaderDelegate({
    required this.name,
    required this.subtitle,
    required this.photo,
    required this.topInset,
    required this.textScaler,
    required this.textDirection,
    required this.reduceMotion,
  });

  final String name;
  final String? subtitle;
  final Uint8List? photo;
  final double topInset;

  /// Everything here is positioned by hand, so the reader's text size has to
  /// be applied by hand with it — and as a *scaler*, never as a factor on a
  /// height: Android's is a curve that grows small text far more than large.
  final TextScaler textScaler;

  final TextDirection textDirection;
  final bool reduceMotion;

  /// Above the circle, under the bar.
  static const double _topGap = USpace.s20;

  /// Between the circle and the name.
  static const double _nameGap = USpace.s16;

  /// Under the last line of text.
  static const double _bottomGap = USpace.s24;

  double _line(TextStyle style) =>
      textScaler.scale(style.fontSize!) * (style.height ?? 1);

  TextStyle get _expandedName => UText.title1;

  TextStyle get _collapsedName => UText.headline;

  TextStyle get _subtitleStyle =>
      UText.subheadline.copyWith(color: UColor.textSecondary);

  double get _subtitleBlock =>
      subtitle == null ? 0 : USpace.s4 + _line(_subtitleStyle);

  @override
  double get minExtent => topInset + ULargeTitleScaffold.barHeight;

  @override
  double get maxExtent =>
      topInset +
      ULargeTitleScaffold.barHeight +
      _topGap +
      ProfilePhotoHeader.expandedSize +
      _nameGap +
      _line(_expandedName) +
      _subtitleBlock +
      _bottomGap;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final double range = math.max(maxExtent - minExtent, 1);
    // 0 with the circle at full size, 1 once it is in the bar.
    final double t = (shrinkOffset / range).clamp(0.0, 1.0);
    // Eased, so the circle leaves slowly and lands softly rather than
    // tracking the finger one-to-one.
    final double travel = UMotion.easeOut.transform(t);
    final Uint8List? bytes = photo;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double size = ui.lerpDouble(
          ProfilePhotoHeader.expandedSize,
          ProfilePhotoHeader.collapsedSize,
          travel,
        )!;
        final TextStyle nameStyle = TextStyle.lerp(
          _expandedName,
          _collapsedName,
          travel,
        )!;
        final double nameWidth = math.min(
          _measure(name, nameStyle),
          width - USpace.screenX * 2,
        );

        // Both ends are centred: the circle over the name at rest, the circle
        // beside it in the bar. Interpolating the two layouts rather than
        // cross-fading them is what makes it one object moving.
        final double barTop =
            topInset + (ULargeTitleScaffold.barHeight - size) / 2;
        final Offset circle = Offset.lerp(
          Offset((width - size) / 2, topInset + _topGap + 44),
          Offset((width - (size + USpace.s8 + nameWidth)) / 2, barTop),
          travel,
        )!;
        final Offset nameAt = Offset.lerp(
          Offset(
            (width - nameWidth) / 2,
            topInset +
                _topGap +
                44 +
                ProfilePhotoHeader.expandedSize +
                _nameGap,
          ),
          Offset(
            circle.dx + size + USpace.s8,
            topInset + (ULargeTitleScaffold.barHeight - _line(nameStyle)) / 2,
          ),
          travel,
        )!;

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // What the circle arrives in. Blur is allowed on the collapsed
              // top bar, and this is one.
              if (travel > 0)
                _BarBacking(
                  height: minExtent,
                  opacity: travel,
                  blurred: !reduceMotion,
                ),
              Positioned(
                left: circle.dx,
                top: circle.dy,
                width: size,
                height: size,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: bytes == null
                      ? null
                      : () => openProfilePhoto(context, bytes, label: name),
                  child: UAvatar(
                    name: name,
                    photo: bytes,
                    size: size,
                    // The hairline belongs to the big one. Around a 30px
                    // circle it is a grey ring, not an edge.
                    ring: travel < 0.5,
                  ),
                ),
              ),
              Positioned(
                left: nameAt.dx,
                top: nameAt.dy,
                width: nameWidth,
                child: IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        name,
                        style: nameStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      // The group goes early: there is nowhere for it in the
                      // bar, and a second line sliding under a 30px circle
                      // reads as a mistake.
                      if (subtitle case final String line
                          when travel < 0.4) ...<Widget>[
                        const SizedBox(height: USpace.s4),
                        Opacity(
                          opacity: (1 - travel * 2.5).clamp(0.0, 1.0),
                          child: Text(
                            line,
                            style: _subtitleStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // The hairline under the bar, last, so it sits over the circle's
              // own edge rather than under it.
              if (travel > 0)
                Positioned(
                  top: minExtent - 1,
                  left: 0,
                  right: 0,
                  height: 1,
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: UColor.hairline.withValues(
                        alpha: UColor.hairline.a * travel,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  double _measure(String text, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final double measured = painter.width;
    painter.dispose();
    return measured;
  }

  @override
  bool shouldRebuild(_PhotoHeaderDelegate old) =>
      old.name != name ||
      old.subtitle != subtitle ||
      old.photo != photo ||
      old.topInset != topInset ||
      old.textScaler != textScaler ||
      old.textDirection != textDirection ||
      old.reduceMotion != reduceMotion;
}

/// The blurred black strip the circle and the name arrive in.
class _BarBacking extends StatelessWidget {
  const _BarBacking({
    required this.height,
    required this.opacity,
    required this.blurred,
  });

  final double height;
  final double opacity;
  final bool blurred;

  @override
  Widget build(BuildContext context) {
    final Widget painted = ColoredBox(
      color: const Color(0xFF000000).withValues(alpha: 0.72 * opacity),
      child: const SizedBox.expand(),
    );

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      // Nothing in the bar is tappable, and it must not eat a tap meant for
      // the circle in front of it.
      child: IgnorePointer(
        child: blurred
            ? ClipRect(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: UBlur.sigma * opacity,
                    sigmaY: UBlur.sigma * opacity,
                  ),
                  child: painted,
                ),
              )
            : painted,
      ),
    );
  }
}

/// The photo on its own, over black — what tapping the circle opens.
///
/// Tap anywhere or flick to close, pinch to zoom. There is no gallery behind
/// it: the portal publishes one photo per student, so there is nothing to
/// swipe sideways to.
Future<void> openProfilePhoto(
  BuildContext context,
  Uint8List photo, {
  required String label,
}) {
  UHaptics.light();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: motionDuration(context, UMotion.quick),
      reverseTransitionDuration: motionDuration(context, UMotion.quick),
      pageBuilder: (BuildContext context, _, _) =>
          _PhotoViewer(photo: photo, label: label),
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        _,
        Widget child,
      ) => FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.photo, required this.label});

  final Uint8List photo;
  final String label;

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop();

    return ColoredBox(
      color: const Color(0xFF000000),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              // The gesture every photo viewer on a phone answers to.
              onVerticalDragEnd: (DragEndDetails details) {
                final double velocity = details.primaryVelocity ?? 0;
                if (velocity.abs() > 300) {
                  close();
                }
              },
              child: Semantics(
                image: true,
                label: label,
                child: InteractiveViewer(
                  maxScale: 4,
                  child: Center(
                    child: Image.memory(photo, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top,
            right: USpace.s8,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              child: const SizedBox(
                width: USpace.minTouch,
                height: USpace.minTouch,
                child: Icon(UIcons.close, size: 24, color: UColor.textPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
