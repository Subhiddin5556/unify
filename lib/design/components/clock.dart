import 'dart:async';

import 'package:flutter/widgets.dart';

/// Where "now" comes from. A test swaps this for a clock that does not move.
typedef NowFn = DateTime Function();

/// Rebuilds [builder] on a tick, and nothing else.
///
/// `docs/architecture.md`: keep per-second clock updates inside the small widgets that need
/// them, never whole screens. So a countdown or a progress ring wraps *itself*
/// in one of these — the Today screen around it does not rebuild.
///
/// The timer aligns itself to the start of each interval, so a minute countdown
/// changes when the minute changes rather than drifting.
class UClock extends StatefulWidget {
  const UClock({
    super.key,
    required this.builder,
    this.interval = const Duration(seconds: 1),
    this.now = DateTime.now,
  });

  final Widget Function(BuildContext context, DateTime now) builder;
  final Duration interval;
  final NowFn now;

  @override
  State<UClock> createState() => _UClockState();
}

class _UClockState extends State<UClock> {
  Timer? _timer;
  late DateTime _now = widget.now();

  @override
  void initState() {
    super.initState();
    _scheduleNextTick();
  }

  @override
  void didUpdateWidget(UClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interval != widget.interval || oldWidget.now != widget.now) {
      _now = widget.now();
      _scheduleNextTick();
    }
  }

  /// Fires on the boundary of the next interval rather than `interval` from now,
  /// so the displayed value changes at the moment it actually becomes true.
  void _scheduleNextTick() {
    _timer?.cancel();
    final int periodMs = widget.interval.inMilliseconds;
    if (periodMs <= 0) {
      return;
    }
    final int sinceEpoch = _now.millisecondsSinceEpoch;
    final int untilBoundary = periodMs - (sinceEpoch % periodMs);
    _timer = Timer(Duration(milliseconds: untilBoundary), _tick);
  }

  void _tick() {
    if (!mounted) {
      return;
    }
    setState(() => _now = widget.now());
    _scheduleNextTick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}
