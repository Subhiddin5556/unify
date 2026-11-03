import 'package:flutter/widgets.dart';

import '../icons.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';
import 'pressable.dart';

/// An iOS-style grouped inset section, used on Profile and in Settings.
///
/// Rows are separated by hairlines inset to the text, never by borders around
/// everything.
class UListSection extends StatelessWidget {
  const UListSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
  });

  final List<Widget> children;

  /// Sentence case — eyebrows are the only uppercase text in the app.
  final String? header;

  /// Explanatory text under the group. Keep it to one or two lines.
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (header != null)
          Padding(
            padding: const EdgeInsets.only(left: USpace.s16, bottom: USpace.s8),
            child: Text(
              header!,
              style: UText.footnote.copyWith(color: UColor.textSecondary),
            ),
          ),
        USurface(
          clip: true,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: USpace.s16),
                    child: ColoredBox(
                      color: UColor.hairline,
                      child: SizedBox(height: 1, width: double.infinity),
                    ),
                  ),
                children[i],
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.only(
              left: USpace.s16,
              right: USpace.s16,
              top: USpace.s8,
            ),
            child: Text(
              footer!,
              style: UText.footnote.copyWith(color: UColor.textTertiary),
            ),
          ),
      ],
    );
  }
}

/// One row inside a [UListSection].
class UListRow extends StatelessWidget {
  const UListRow({
    super.key,
    required this.label,
    this.icon,
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.showChevron = true,
  });

  final String label;

  /// A small rounded tile at the head of the row, as Telegram's settings rows
  /// have.
  ///
  /// **Monochrome, deliberately.** Telegram gives every tile its own colour;
  /// `docs/design-system.md` gives colour one job each — amber is *now*, blue is *next* —
  /// and a row of eight hues would spend the app's whole vocabulary on
  /// decoration. The tile is a surface step with a grey glyph: it does the
  /// work a colour tile does, which is to make a row scannable by shape, and
  /// says nothing it does not mean.
  final IconData? icon;

  /// The current setting, shown in secondary text on the right.
  final String? value;

  /// Replaces [value] and the chevron — a toggle, for instance.
  final Widget? trailing;

  final VoidCallback? onTap;
  final bool destructive;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final bool tappable = onTap != null;
    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: USpace.s16,
        vertical: USpace.s12,
      ),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            UIconTile(icon: icon!, destructive: destructive),
            const SizedBox(width: USpace.s12),
          ],
          Expanded(
            child: Text(
              label,
              style: UText.body.copyWith(
                color: destructive ? UColor.danger : UColor.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null)
            trailing!
          else ...<Widget>[
            if (value != null)
              Flexible(
                child: Text(
                  value!,
                  style: UText.body.copyWith(color: UColor.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (tappable && showChevron) ...<Widget>[
              const SizedBox(width: USpace.s8),
              const Icon(UIcons.chevron, size: 16, color: UColor.textTertiary),
            ],
          ],
        ],
      ),
    );

    // Keeps every row at the 48dp minimum even when its text is short.
    final Widget sized = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: USpace.minTouch),
      child: content,
    );

    if (!tappable) {
      return sized;
    }
    return UPressable(
      onTap: onTap,
      haptic: UPressHaptic.selection,
      // A list row shouldn't shrink like a button; a gentle dim is enough.
      scale: 1,
      dim: 0.6,
      child: sized,
    );
  }
}

/// The rounded tile a row's icon sits in.
///
/// 28dp with a 10px continuous corner — the chip radius, because that is what
/// a shape this size is. Grey on a surface step: see [UListRow.icon] for why
/// it is not one of Telegram's eight colours.
class UIconTile extends StatelessWidget {
  const UIconTile({super.key, required this.icon, this.destructive = false});

  final IconData icon;

  /// Signing out, and nothing else. The one row where the colour is the point.
  final bool destructive;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: destructive ? UColor.tint(UColor.danger) : UColor.surfaceHighest,
      shape: USquircle.border(URadius.chip),
    ),
    child: SizedBox(
      width: 28,
      height: 28,
      child: Icon(
        icon,
        size: 16,
        color: destructive ? UColor.danger : UColor.textSecondary,
      ),
    ),
  );
}

/// A fact about the student: the value, with what it is underneath.
///
/// This is Telegram's info row — the phone number in body text with "Mobile"
/// in grey under it — and it is the right shape for a portal profile too. The
/// value is what somebody is looking for, so it goes first and in primary
/// text; the caption is only there to say which field they are looking at.
///
/// Tapping copies, which is the only thing a read-only row can usefully do and
/// the thing a student actually needs from a student code they are about to
/// type into a form. The caller says what to copy and shows the toast, because
/// what "copied" should say is a matter for the screen.
class UDetailRow extends StatelessWidget {
  const UDetailRow({
    super.key,
    required this.value,
    required this.caption,
    this.onTap,
    this.tabular = false,
  });

  final String value;

  /// Sentence case, like a list section's header.
  final String caption;

  /// Copying, in practice.
  final VoidCallback? onTap;

  /// For a student code, which is an identifier rather than a word.
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = tabular ? UText.body.tabular : UText.body;

    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: USpace.s16,
        vertical: USpace.s12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            value,
            style: style,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 1),
          Text(
            caption,
            style: UText.footnote.copyWith(color: UColor.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    // Full width, or the section's own Column centres a row narrower than
    // the card and the captions stop lining up with everything else.
    final Widget sized = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: USpace.minTouch,
        minWidth: double.infinity,
      ),
      child: content,
    );

    if (onTap == null) {
      return sized;
    }
    return UPressable(
      onTap: onTap,
      haptic: UPressHaptic.selection,
      scale: 1,
      dim: 0.6,
      child: sized,
    );
  }
}
