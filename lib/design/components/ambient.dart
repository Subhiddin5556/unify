import 'package:flutter/widgets.dart';

import '../accent.dart';
import '../tokens.dart';

/// The very soft glow behind the Today header.
///
/// Readme §4.2: Today only, at most 18% opacity, amber from 06:00 to 17:59 and
/// blue from 18:00 to 05:59. Admin mode is always blue. It is the one piece of
/// atmosphere in the app, so it stays below the threshold of noticing.
class UAmbientGlow extends StatelessWidget {
  const UAmbientGlow({
    super.key,
    required this.now,
    this.height = 280,
  });

  final DateTime now;
  final double height;

  /// Daylight hours get amber; evening and night get blue.
  static bool isDaytime(DateTime at) => at.hour >= 6 && at.hour < 18;

  @override
  Widget build(BuildContext context) {
    final UAccent accent = UAccent.of(context);
    // Admin mode is always blue; student mode follows the clock.
    final Color color = accent == UAccent.admin
        ? UColor.next
        : (isDaytime(now) ? UColor.now : UColor.next);

    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -1),
              radius: 1.1,
              colors: <Color>[
                color.withValues(alpha: UColor.ambientOpacity),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
