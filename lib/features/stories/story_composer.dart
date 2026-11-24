import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../data/stories/stories_client.dart';
import '../../data/stories/stories_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/pressable.dart';
import '../../design/components/toast.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models/story.dart';
import '../../l10n/app_localizations.dart';
import 'story_text_style.dart';

/// Opens the composer. Only ever reached from the row's plus tile, which only
/// appears when the server said this account may publish — and the server
/// checks again when Publish is tapped, because a hidden button is a
/// courtesy and not a lock.
Future<void> openStoryComposer(
  BuildContext context,
) => Navigator.of(context, rootNavigator: true).push(
  PageRouteBuilder<void>(
    barrierColor: UColor.bg,
    transitionDuration: UMotion.sheet,
    reverseTransitionDuration: UMotion.quick,
    pageBuilder: (_, _, _) => const StoryComposer(),
    transitionsBuilder: (_, Animation<double> animation, _, Widget child) =>
        SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: UMotion.easeOut)),
          child: FadeTransition(opacity: animation, child: child),
        ),
  ),
);

/// Everything a story can be, and nothing else.
///
/// A photo, a line of text, three sizes, four colours, three faces and an
/// alignment. The restraint is the design: every control added here is one
/// more thing a department can get wrong at eight in the morning, and a
/// story that is up for six hours is not worth a layout engine.
class StoryComposer extends ConsumerStatefulWidget {
  const StoryComposer({super.key});

  static const List<int> durations = <int>[1, 3, 6, 12, 24];
  static const int defaultDuration = 6;

  @override
  ConsumerState<StoryComposer> createState() => _StoryComposerState();
}

class _StoryComposerState extends ConsumerState<StoryComposer> {
  final TextEditingController _text = TextEditingController();
  StoryStyle _style = const StoryStyle();
  int _hours = StoryComposer.defaultDuration;
  Uint8List? _photo;
  String? _photoName;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final L l10n = L.of(context);
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        // The server shrinks to 1440 anyway; doing it here too means a 12MP
        // photo is not carried over the network first.
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (picked == null) return;
      final Uint8List bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoName = picked.name;
      });
    } on Object {
      if (!mounted) return;
      showUToast(context, l10n.storiesPhotoFailed, isError: true);
    }
  }

  Future<void> _publish() async {
    final L l10n = L.of(context);
    final String text = _text.text.trim();
    if (text.isEmpty && _photo == null) {
      showUToast(context, l10n.storiesNeedSomething, isError: true);
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(storiesClientProvider)
          .publish(
            text: text,
            style: _style,
            durationHours: _hours,
            photo: _photo,
            photoFilename: _photoName,
          );
      ref.invalidate(storiesProvider);
      if (!mounted) return;
      showUToast(context, l10n.storiesPublished, success: true);
      Navigator.of(context).maybePop();
    } on StoriesFailure catch (failure) {
      if (!mounted) return;
      setState(() => _busy = false);
      // The server's own wording: it knows whether this was a photo it could
      // not read, a duration it does not offer, or an account it no longer
      // trusts, and all three are worth saying out loud.
      showUToast(context, failure.message, isError: true);
    } on Object {
      if (!mounted) return;
      setState(() => _busy = false);
      showUToast(context, l10n.storiesPublishFailed, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final StoriesSession? session = ref.watch(storiesClientProvider).session;
    final DateTime endsAt = ref
        .watch(nowProvider)()
        .add(Duration(hours: _hours));
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final EdgeInsets safe = MediaQuery.paddingOf(context);

    return ColoredBox(
      color: UColor.bg,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                USpace.screenX,
                USpace.s12,
                USpace.s8,
                0,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(l10n.storiesNew, style: UText.title2),
                        if (session != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            l10n.storiesPostingAs(session.shortName),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: UText.footnote.copyWith(
                              color: UColor.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  UPressable(
                    onTap: () => Navigator.of(context).maybePop(),
                    semanticLabel: l10n.storiesClose,
                    child: Padding(
                      padding: const EdgeInsets.all(USpace.s12),
                      child: Text(
                        l10n.actionCancel,
                        style: UText.callout.copyWith(color: UColor.next),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  USpace.screenX,
                  USpace.s16,
                  USpace.screenX,
                  USpace.s24,
                ),
                children: <Widget>[
                  _Canvas(
                    photo: _photo,
                    text: _text.text,
                    style: _style,
                    l10n: l10n,
                    onPick: _busy ? null : _pickPhoto,
                    onRemove: _photo == null || _busy
                        ? null
                        : () => setState(() {
                            _photo = null;
                            _photoName = null;
                          }),
                  ),
                  const SizedBox(height: USpace.s16),
                  _Field(
                    controller: _text,
                    l10n: l10n,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: USpace.s16),
                  _Tools(
                    style: _style,
                    l10n: l10n,
                    onChanged: (StoryStyle next) =>
                        setState(() => _style = next),
                  ),
                  const SizedBox(height: USpace.s24),
                  Text(
                    l10n.storiesVisibleFor,
                    style: UText.eyebrow.copyWith(color: UColor.textSecondary),
                  ),
                  const SizedBox(height: USpace.s12),
                  _Durations(
                    selected: _hours,
                    l10n: l10n,
                    onChanged: (int hours) => setState(() => _hours = hours),
                  ),
                  const SizedBox(height: USpace.s12),
                  Text(
                    l10n.storiesDisappearsAt(
                      DateFormat('HH:mm', locale).format(endsAt),
                    ),
                    style: UText.footnote.copyWith(color: UColor.textSecondary),
                  ),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.fromLTRB(
                USpace.screenX,
                0,
                USpace.screenX,
                USpace.s16 + (safe.bottom > 0 ? 0 : USpace.s8),
              ),
              child: UPrimaryButton(
                label: l10n.storiesPublish,
                busy: _busy,
                onPressed: _busy ? null : _publish,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The story as it will look, at the size it will look it.
class _Canvas extends StatelessWidget {
  const _Canvas({
    required this.photo,
    required this.text,
    required this.style,
    required this.l10n,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? photo;
  final String text;
  final StoryStyle style;
  final L l10n;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 5 / 6,
    child: ClipPath(
      clipper: ShapeBorderClipper(shape: USquircle.border(URadius.card)),
      child: ColoredBox(
        color: UColor.surfaceHighest,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (photo != null)
              Image.memory(photo!, fit: BoxFit.cover, gaplessPlayback: true)
            else
              UPressable(
                onTap: onPick,
                child: Center(
                  child: Text(
                    l10n.storiesAddPhoto,
                    style: UText.callout.copyWith(color: UColor.textSecondary),
                  ),
                ),
              ),

            if (photo != null)
              IgnorePointer(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: 190,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: <Color>[Color(0x9E000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                ),
              ),

            if (text.trim().isNotEmpty)
              Positioned(
                left: USpace.s20,
                right: USpace.s20,
                bottom: USpace.s24,
                child: IgnorePointer(
                  child: Text(
                    text,
                    textAlign: StoryText.alignOf(style.align),
                    // Scaled, because this box is not a phone screen: the
                    // preview has to be wrong about its size or it would be
                    // wrong about its proportions, and proportions are what
                    // somebody is judging.
                    style: StoryText.styleFor(style, scale: 0.78),
                  ),
                ),
              ),

            Positioned(
              top: USpace.s12,
              right: USpace.s12,
              child: Row(
                children: <Widget>[
                  if (onRemove != null)
                    _Chip(label: l10n.storiesRemovePhoto, onTap: onRemove),
                  if (onRemove != null) const SizedBox(width: USpace.s8),
                  _Chip(
                    label: photo == null
                        ? l10n.storiesAddPhoto
                        : l10n.storiesChangePhoto,
                    onTap: onPick,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: onTap,
    child: Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: USpace.s12),
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: const Color(0x8C000000),
        shape: USquircle.border(URadius.chip),
      ),
      child: Text(
        label,
        style: UText.caption1.copyWith(color: const Color(0xFFFFFFFF)),
      ),
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.l10n,
    required this.onChanged,
  });

  final TextEditingController controller;
  final L l10n;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    decoration: ShapeDecoration(
      color: UColor.surface,
      shape: USquircle.border(URadius.input),
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: USpace.s16,
      vertical: USpace.s12,
    ),
    child: EditableText(
      controller: controller,
      focusNode: FocusNode(),
      style: UText.body.copyWith(color: UColor.textPrimary),
      cursorColor: UColor.now,
      backgroundCursorColor: UColor.surfaceHighest,
      maxLines: 3,
      minLines: 1,
      onChanged: onChanged,
    ),
  );
}

class _Tools extends StatelessWidget {
  const _Tools({
    required this.style,
    required this.l10n,
    required this.onChanged,
  });

  final StoryStyle style;
  final L l10n;
  final ValueChanged<StoryStyle> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Semantics(
        label: l10n.storiesTextSize,
        child: Row(
          children: <Widget>[
            for (final StoryTextSize size in StoryTextSize.values) ...<Widget>[
              if (size != StoryTextSize.values.first)
                const SizedBox(width: USpace.s8),
              _Tool(
                selected: style.size == size,
                onTap: () => onChanged(style.copyWith(size: size)),
                child: Text(
                  'Aa',
                  style: UText.callout.copyWith(
                    fontSize: switch (size) {
                      StoryTextSize.small => 13,
                      StoryTextSize.medium => 16,
                      StoryTextSize.large => 20,
                    },
                    fontWeight: FontWeight.w600,
                    color: UColor.textPrimary,
                  ),
                ),
              ),
            ],
            const Spacer(),
            Semantics(
              label: l10n.storiesTextColour,
              child: Row(
                children: <Widget>[
                  for (final StoryTextColour colour
                      in StoryTextColour.values) ...<Widget>[
                    if (colour != StoryTextColour.values.first)
                      const SizedBox(width: USpace.s8),
                    _Swatch(
                      colour: StoryText.colourOf(colour),
                      selected: style.colour == colour,
                      onTap: () => onChanged(style.copyWith(colour: colour)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: USpace.s12),
      Semantics(
        label: l10n.storiesTextFont,
        child: Row(
          children: <Widget>[
            for (final StoryFont font in StoryFont.values) ...<Widget>[
              if (font != StoryFont.values.first)
                const SizedBox(width: USpace.s8),
              _Tool(
                selected: style.font == font,
                onTap: () => onChanged(style.copyWith(font: font)),
                child: Text(
                  switch (font) {
                    StoryFont.sans => 'Aa',
                    StoryFont.serif => 'Aa',
                    StoryFont.mono => 'Aa',
                  },
                  style:
                      StoryText.styleFor(
                        StoryStyle(font: font, size: StoryTextSize.small),
                        scale: 0.8,
                      ).copyWith(
                        shadows: const <Shadow>[],
                        color: UColor.textPrimary,
                      ),
                ),
              ),
            ],
            const Spacer(),
            for (final StoryAlign align in StoryAlign.values) ...<Widget>[
              if (align != StoryAlign.values.first)
                const SizedBox(width: USpace.s8),
              _Tool(
                selected: style.align == align,
                onTap: () => onChanged(style.copyWith(align: align)),
                child: _AlignGlyph(align: align),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.child,
    required this.selected,
    required this.onTap,
  });

  final Widget child;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: onTap,
    child: Container(
      width: 48,
      height: 44,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: selected ? UColor.surfaceRaised : UColor.surface,
        shape: USquircle.border(
          URadius.chip,
          side: selected
              ? const BorderSide(color: UColor.now, width: 2)
              : BorderSide.none,
        ),
      ),
      child: child,
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.colour,
    required this.selected,
    required this.onTap,
  });

  final Color colour;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: colour,
          shape: BoxShape.circle,
          border: Border.all(
            // Black on black needs an outline or the swatch is a hole.
            color: selected ? UColor.now : UColor.hairline,
            width: selected ? 2.5 : 1,
          ),
        ),
      ),
    ),
  );
}

class _AlignGlyph extends StatelessWidget {
  const _AlignGlyph({required this.align});

  final StoryAlign align;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(18, 12), painter: _AlignPainter(align));
}

class _AlignPainter extends CustomPainter {
  const _AlignPainter(this.align);

  final StoryAlign align;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = UColor.textPrimary
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const List<double> widths = <double>[1, 0.62, 1, 0.62];
    for (int row = 0; row < widths.length; row++) {
      final double width = size.width * widths[row];
      final double y = row * (size.height / (widths.length - 1));
      final double x = switch (align) {
        StoryAlign.left => 0,
        StoryAlign.centre => (size.width - width) / 2,
        StoryAlign.right => size.width - width,
      };
      canvas.drawLine(Offset(x, y), Offset(x + width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_AlignPainter oldDelegate) => oldDelegate.align != align;
}

class _Durations extends StatelessWidget {
  const _Durations({
    required this.selected,
    required this.l10n,
    required this.onChanged,
  });

  final int selected;
  final L l10n;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      for (final int hours in StoryComposer.durations) ...<Widget>[
        if (hours != StoryComposer.durations.first)
          const SizedBox(width: USpace.s8),
        Expanded(
          child: UPressable(
            onTap: () => onChanged(hours),
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: hours == selected ? UColor.now : UColor.surface,
                shape: USquircle.border(URadius.chip),
              ),
              child: Text(
                l10n.storiesHours(hours),
                style: UText.subheadline.copyWith(
                  color: hours == selected
                      ? UColor.onBrand
                      : UColor.textPrimary,
                  fontWeight: hours == selected
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
