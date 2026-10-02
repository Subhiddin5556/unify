import 'package:flutter/widgets.dart';

import '../accent.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';
import 'pressable.dart';

/// The one filled button on a screen.
///
/// Readme §4.2: **at most one filled button per screen**, and its label is
/// always black. It fills the width at 56 tall, with the label in headline
/// weight. Colour comes from the [UAccent] in scope — amber for students, blue
/// for admin.
class UPrimaryButton extends StatelessWidget {
  const UPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.busy = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Shows a quiet progress dot instead of the label, and blocks taps.
  final bool busy;

  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    final Color fill = destructive ? UColor.danger : UAccent.colorOf(context);

    return UPressable(
      onTap: enabled ? onPressed : null,
      semanticLabel: label,
      child: SizedBox(
        height: USpace.s56,
        width: double.infinity,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: enabled ? fill : UColor.surfaceHighest,
            shape: USquircle.border(URadius.button),
          ),
          child: Center(
            child: busy
                ? const _ButtonSpinner(color: UColor.onBrand)
                : Text(
                    label,
                    style: UText.headline.copyWith(
                      color: enabled ? UColor.onBrand : UColor.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ),
      ),
    );
  }
}

/// The quieter sibling: a raised surface with normal text. Use for the second
/// action on a screen, and for anything that isn't the one thing we want tapped.
class USecondaryButton extends StatelessWidget {
  const USecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    return UPressable(
      onTap: onPressed,
      semanticLabel: label,
      child: SizedBox(
        height: USpace.s56,
        width: double.infinity,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: UColor.surfaceRaised,
            shape: USquircle.border(URadius.button),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                icon!,
                const SizedBox(width: USpace.s8),
              ],
              Flexible(
                child: Text(
                  label,
                  style: UText.headline.copyWith(
                    color: enabled
                        ? UColor.textPrimary
                        : UColor.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A bare text action, in the accent colour. No fill, no border.
class UTextButton extends StatelessWidget {
  const UTextButton({
    super.key,
    required this.label,
    this.onPressed,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final Color color = destructive
        ? UColor.danger
        : UAccent.colorOf(context);
    return UPressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Padding(
        // Keeps the touch target at 48 without making the label look padded.
        padding: const EdgeInsets.symmetric(
          horizontal: USpace.s12,
          vertical: USpace.s12,
        ),
        child: Text(
          label,
          style: UText.headline.copyWith(
            color: onPressed == null ? UColor.textTertiary : color,
          ),
        ),
      ),
    );
  }
}

/// Three dots that breathe. Deliberately not a Material spinner.
class _ButtonSpinner extends StatefulWidget {
  const _ButtonSpinner({required this.color});

  final Color color;

  @override
  State<_ButtonSpinner> createState() => _ButtonSpinnerState();
}

class _ButtonSpinnerState extends State<_ButtonSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(3, (int i) {
          final double phase = (_controller.value - i * 0.16) % 1.0;
          final double lift = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Opacity(
              opacity: 0.35 + 0.65 * lift,
              child: _Dot(color: widget.color),
            ),
          );
        }),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 7,
    height: 7,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}
