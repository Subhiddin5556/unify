import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// The brand colour that drives primary actions.
///
/// It used to be two: amber for students, blue for the admin panel, chosen by
/// an inherited scope so that wrapping the panel in one widget re-tinted it.
/// There is no admin panel any more — the university's own portal is the only
/// place a timetable is edited — so every primary action in the app is amber,
/// and the scope that chose between them was machinery for a choice nobody
/// makes.
abstract final class UAccent {
  /// Amber. `docs/architecture.md`: it means *now*, and a primary action is the thing to
  /// do now.
  static const Color color = UColor.now;

  /// Kept as a function because the components ask per-build, and because a
  /// second accent — a dark-on-light print view, say — would come back here
  /// rather than to every caller.
  static Color colorOf(BuildContext context) => color;
}
