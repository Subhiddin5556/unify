import 'package:flutter/widgets.dart';

import '../../design/illustrations/illustrations.dart';
import '../../design/logo.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import 'gallery_kit.dart';

/// The foundations half of the Design Gallery: logo, colour, type, illustrations.
class GalleryFoundations extends StatelessWidget {
  const GalleryFoundations({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      _LogoSection(),
      _ColourSection(),
      _TypeSection(),
      _IllustrationSection(),
    ],
  );
}

class _LogoSection extends StatelessWidget {
  const _LogoSection();

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Logo',
    note: 'Same geometry as brand/app-icon.svg and the launcher icon.',
    children: <Widget>[
      GallerySpecimen(
        label: 'Lockup — draws itself, then the wordmark fades up',
        child: Align(
          alignment: Alignment.centerLeft,
          child: UnifyLockup(),
        ),
      ),
      GallerySpecimen(
        label: 'Mark at 64, 40, 24',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            UnifyMark(size: 64),
            SizedBox(width: USpace.s16),
            UnifyMark(size: 40),
            SizedBox(width: USpace.s16),
            UnifyMark(size: 24),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'Wordmark',
        child: Align(
          alignment: Alignment.centerLeft,
          child: UnifyWordmark(),
        ),
      ),
    ],
  );
}

class _ColourSection extends StatelessWidget {
  const _ColourSection();

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Colour',
    note: 'Amber is now. Blue is next. Nothing else is coloured.',
    children: <Widget>[
      const GallerySpecimen(
        label: 'Brand',
        child: Row(
          children: <Widget>[
            GallerySwatch(name: 'now', color: UColor.now),
            SizedBox(width: USpace.s12),
            GallerySwatch(name: 'next', color: UColor.next),
            SizedBox(width: USpace.s12),
            GallerySwatch(name: 'danger', color: UColor.danger),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'Surfaces',
        child: Row(
          children: <Widget>[
            GallerySwatch(name: 'bg', color: UColor.bg, outlined: true),
            SizedBox(width: USpace.s12),
            GallerySwatch(name: 'surface', color: UColor.surface),
            SizedBox(width: USpace.s12),
            GallerySwatch(name: 'raised', color: UColor.surfaceRaised),
            SizedBox(width: USpace.s12),
            GallerySwatch(name: 'highest', color: UColor.surfaceHighest),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'Subject palette — only ever a 3px bar and a 6px dot',
        child: Wrap(
          spacing: USpace.s8,
          runSpacing: USpace.s8,
          children: UColor.subjectPalette
              .map(
                (Color c) => SizedBox(
                  width: 40,
                  height: 24,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      ),
    ],
  );
}

class _TypeSection extends StatelessWidget {
  const _TypeSection();

  @override
  Widget build(BuildContext context) {
    final List<(String, TextStyle)> styles = <(String, TextStyle)>[
      ('largeTitle 34/41', UText.largeTitle),
      ('title1 28/34', UText.title1),
      ('title2 22/28', UText.title2),
      ('title3 20/25', UText.title3),
      ('headline 17/22', UText.headline),
      ('body 17/22', UText.body),
      ('callout 16/21', UText.callout),
      ('subheadline 15/20', UText.subheadline),
      ('footnote 13/18', UText.footnote),
      ('caption1 12/16', UText.caption1),
      ('caption2 11/13', UText.caption2),
    ];

    return GallerySection(
      title: 'Typography',
      note: 'Inter and Inter Display, with Inter’s dynamic tracking.',
      children: <Widget>[
        for (final (String name, TextStyle style) in styles)
          Padding(
            padding: const EdgeInsets.only(bottom: USpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  style: UText.caption2.copyWith(color: UColor.textTertiary),
                ),
                Text('Know what’s now', style: style),
              ],
            ),
          ),
        const SizedBox(height: USpace.s8),
        GallerySpecimen(
          label: 'Tabular figures — digits never jump',
          child: Text('08:00 09:30 11:00 13:20', style: UText.title2.tabular),
        ),
      ],
    );
  }
}

class _IllustrationSection extends StatelessWidget {
  const _IllustrationSection();

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Illustrations',
    note: 'Drawn in code, in white and the two brand colours only.',
    children: <Widget>[
      Wrap(
        spacing: USpace.s24,
        runSpacing: USpace.s16,
        children: <Widget>[
          _Illo(label: 'Weekend', child: UIllustration.moon(size: 80)),
          _Illo(label: 'Free day', child: UIllustration.sun(size: 80)),
          _Illo(label: 'Holiday', child: UIllustration.pennant(size: 80)),
          _Illo(
            label: 'Not started',
            child: UIllustration.semesterAhead(size: 80),
          ),
          _Illo(label: 'Ended', child: UIllustration.semesterDone(size: 80)),
        ],
      ),
    ],
  );
}

class _Illo extends StatelessWidget {
  const _Illo({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      child,
      Text(
        label,
        style: UText.caption2.copyWith(color: UColor.textTertiary),
      ),
    ],
  );
}
