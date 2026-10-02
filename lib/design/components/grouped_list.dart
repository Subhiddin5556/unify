import 'package:flutter/widgets.dart';
import '../icons.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';
import 'pressable.dart';

/// An iOS-style grouped inset section, used throughout Settings and admin's More.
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
            padding: const EdgeInsets.only(
              left: USpace.s16,
              bottom: USpace.s8,
            ),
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
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.showChevron = true,
  });

  final String label;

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
              const Icon(
                UIcons.chevron,
                size: 16,
                color: UColor.textTertiary,
              ),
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
