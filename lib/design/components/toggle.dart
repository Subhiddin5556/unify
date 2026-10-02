import 'package:flutter/cupertino.dart';

import '../accent.dart';
import '../haptics.dart';
import '../tokens.dart';

/// A switch.
///
/// Readme §4.7 forbids the Material `Switch`; `CupertinoSwitch` themed to our
/// colours is the sanctioned alternative. On means the accent colour — amber for
/// students, blue for admin — and off is a plain raised surface.
class UToggle extends StatelessWidget {
  const UToggle({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(
    value: value,
    activeTrackColor: UAccent.colorOf(context),
    inactiveTrackColor: UColor.surfaceHighest,
    thumbColor: UColor.textPrimary,
    onChanged: onChanged == null
        ? null
        : (bool next) {
            UHaptics.selection();
            onChanged!(next);
          },
  );
}
