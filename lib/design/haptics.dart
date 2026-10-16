import 'dart:async';

import 'package:flutter/services.dart';

/// Haptics confirm actions. They are part of how the app feels finished, so
/// they are deliberate and sparing — never on scroll, never on every tap.
///
/// Every one of these returns `void` and swallows its own failures. A haptic is
/// the least important thing happening at the moment it fires: a phone with no
/// vibrator, or a test with no platform behind the channel, must not be able to
/// take a sign-in down with it — which is exactly what awaiting one did.
abstract final class UHaptics {
  /// Day changes and segmented controls.
  static void selection() => _fire(HapticFeedback.selectionClick);

  /// Primary buttons.
  static void light() => _fire(HapticFeedback.lightImpact);

  /// Success: signed in, saved, done.
  static void success() => _fire(HapticFeedback.mediumImpact);

  /// Errors.
  static void error() => _fire(HapticFeedback.heavyImpact);

  static void _fire(Future<void> Function() feedback) {
    unawaited(_quietly(feedback));
  }

  static Future<void> _quietly(Future<void> Function() feedback) async {
    try {
      await feedback();
    } on Object {
      // No vibrator, no platform, no matter.
    }
  }
}
