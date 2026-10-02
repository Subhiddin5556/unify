import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Which brand colour drives the primary actions on this part of the tree.
///
/// Student mode is amber; admin mode is blue. Everything that needs an accent
/// reads it from here instead of taking a parameter, so wrapping the admin
/// shell in one [UAccentScope] re-tints the whole panel.
enum UAccent {
  student(UColor.now),
  admin(UColor.next);

  const UAccent(this.color);

  final Color color;

  static UAccent of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<UAccentScope>()
          ?.accent ??
      UAccent.student;

  /// The accent colour in scope. The common case.
  static Color colorOf(BuildContext context) => of(context).color;
}

class UAccentScope extends InheritedWidget {
  const UAccentScope({
    super.key,
    required this.accent,
    required super.child,
  });

  final UAccent accent;

  @override
  bool updateShouldNotify(UAccentScope oldWidget) => accent != oldWidget.accent;
}
