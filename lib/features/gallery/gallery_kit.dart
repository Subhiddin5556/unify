import 'package:flutter/widgets.dart';

import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';

/// Shared furniture for the Design Gallery.

/// A titled block of specimens.
class GallerySection extends StatelessWidget {
  const GallerySection({
    super.key,
    required this.title,
    required this.children,
    this.note,
  });

  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: USpace.s40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: UText.title3),
        if (note != null) ...<Widget>[
          const SizedBox(height: USpace.s4),
          Text(
            note!,
            style: UText.footnote.copyWith(color: UColor.textTertiary),
          ),
        ],
        const SizedBox(height: USpace.s16),
        ...children,
      ],
    ),
  );
}

/// One labelled specimen.
class GallerySpecimen extends StatelessWidget {
  const GallerySpecimen({
    super.key,
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: USpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: UText.caption1.copyWith(color: UColor.textTertiary),
        ),
        const SizedBox(height: USpace.s8),
        child,
      ],
    ),
  );
}

/// A colour chip with its token name and value.
class GallerySwatch extends StatelessWidget {
  const GallerySwatch({
    super.key,
    required this.name,
    required this.color,
    this.outlined = false,
  });

  final String name;
  final Color color;

  /// For near-black surfaces, which need an edge to be visible at all.
  final bool outlined;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      SizedBox(
        width: 72,
        height: 48,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: color,
            shape: USquircle.border(
              URadius.chip,
              side: outlined ? USquircle.hairline : BorderSide.none,
            ),
          ),
        ),
      ),
      const SizedBox(height: USpace.s4),
      SizedBox(
        width: 72,
        child: Text(
          name,
          style: UText.caption2.copyWith(color: UColor.textSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}
