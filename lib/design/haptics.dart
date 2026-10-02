import 'package:flutter/services.dart';

/// Haptics confirm actions. They are part of how the app feels finished, so
/// they are deliberate and sparing — never on scroll, never on every tap.
abstract final class UHaptics {
  /// Day changes and segmented controls.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// Primary buttons.
  static Future<void> light() => HapticFeedback.lightImpact();

  /// Success: a code accepted, a timetable published.
  static Future<void> success() => HapticFeedback.mediumImpact();

  /// Errors.
  static Future<void> error() => HapticFeedback.heavyImpact();
}
