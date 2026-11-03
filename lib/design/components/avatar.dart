import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../typography.dart';

/// The student's own photo, or their initials.
///
/// Plenty of portal accounts have no photo, and a phone that has never been
/// online has not fetched the one it does have — so initials are a first-class
/// state here rather than a failure. There is no silhouette placeholder: a grey
/// stranger is the stock-art look `docs/design-system.md` rules out.
class UAvatar extends StatelessWidget {
  const UAvatar({
    super.key,
    required this.name,
    this.photo,
    this.size = 56,
    this.ring = false,
  });

  /// The name the initials come from. The username does as well as a name.
  final String name;

  /// JPEG bytes from the portal. Null while they load, and null for good when
  /// there are none.
  final Uint8List? photo;

  final double size;

  /// A 1px hairline around it, for the hero on Profile.
  ///
  /// Not a shadow: `docs/design-system.md` has no drop shadows anywhere, and depth here
  /// comes from the ring plus the surface step the photo sits on. A glow or a
  /// soft shadow would be the one thing on the screen breaking that rule, and
  /// it would look it.
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = photo;

    final Widget circle = ClipOval(
      child: ColoredBox(
        color: UColor.surfaceRaised,
        child: bytes == null
            ? Center(child: Text(_initials, style: _style))
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                width: size,
                height: size,
                // A photo the decoder cannot read is a photo nobody needs to
                // hear about.
                errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
                    Center(child: Text(_initials, style: _style)),
              ),
      ),
    );

    return SizedBox(
      width: size,
      height: size,
      child: ring
          ? DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: UColor.hairline),
              ),
              child: Padding(padding: const EdgeInsets.all(3), child: circle),
            )
          : circle,
    );
  }

  /// "Shahzod Karimov" → SK; "210145" → 21. At most two characters, because
  /// three in a circle this size stops being legible.
  ///
  /// Public because the photo header on Profile draws the same two letters at
  /// display size when there is no photo, and two copies of this would be two
  /// chances to disagree about a student with one name.
  static String initialsFor(String name) {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String word) => word.isNotEmpty)
        .toList(growable: false);
    if (words.isEmpty) {
      return '';
    }
    if (words.length == 1) {
      final String word = words.single;
      return (word.length < 2 ? word : word.substring(0, 2)).toUpperCase();
    }
    return (words.first.substring(0, 1) + words[1].substring(0, 1))
        .toUpperCase();
  }

  String get _initials => initialsFor(name);

  TextStyle get _style => (size >= 48 ? UText.title3 : UText.subheadline)
      .copyWith(color: UColor.textSecondary, fontWeight: FontWeight.w600);
}
