import 'package:flutter/widgets.dart';

import '../haptics.dart';
import '../motion.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';

/// Shows a brief message near the bottom of the screen.
///
/// This is what Unify has instead of a Material `SnackBar`: no action button, no
/// slide-up bar across the full width, no theme of its own. It says one short
/// thing and leaves.
/// [success] fires the medium impact `docs/design-system.md` asks for on "a code accepted,
/// a timetable published". Tying the haptic to the message, rather than to each
/// call site, is what stops the tenth one forgetting it.
void showUToast(
  BuildContext context,
  String message, {
  bool isError = false,
  bool success = false,
  Duration duration = const Duration(seconds: 3),
}) {
  if (isError) {
    UHaptics.error();
  } else if (success) {
    UHaptics.success();
  }

  final OverlayState overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (BuildContext context) => _Toast(
      message: message,
      isError: isError,
      duration: duration,
      onDone: entry.remove,
    ),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.isError,
    required this.duration,
    required this.onDone,
  });

  final String message;
  final bool isError;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: UMotion.quick,
    reverseDuration: UMotion.quick,
  );
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    Future<void>.delayed(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissed || !mounted) {
      return;
    }
    _dismissed = true;
    await _controller.reverse();
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> curved = CurvedAnimation(
      parent: _controller,
      curve: UMotion.easeOut,
    );
    return Positioned(
      left: USpace.s20,
      right: USpace.s20,
      bottom: MediaQuery.paddingOf(context).bottom + USpace.s32,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: curved,
          builder: (BuildContext context, Widget? child) {
            final Widget faded = Opacity(opacity: curved.value, child: child);
            // "Remove animations" means a plain fade, with no travelling.
            if (reduceMotion(context)) {
              return faded;
            }
            return Transform.translate(
              offset: Offset(0, 12 * (1 - curved.value)),
              child: faded,
            );
          },
          child: Center(
            child: USurface(
              color: UColor.surfaceRaised,
              radius: URadius.button,
              padding: const EdgeInsets.symmetric(
                horizontal: USpace.s16,
                vertical: USpace.s12,
              ),
              child: Text(
                widget.message,
                style: UText.subheadline.copyWith(
                  color: widget.isError ? UColor.danger : UColor.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
