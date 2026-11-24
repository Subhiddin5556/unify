import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models/story.dart';

/// How a story's four style choices become a `TextStyle`.
///
/// One place, because the composer's preview and the viewer have to agree
/// exactly — a preview that lies is worse than no preview.
abstract final class StoryText {
  static double sizeOf(StoryTextSize size) => switch (size) {
    StoryTextSize.small => 20,
    StoryTextSize.medium => 28,
    StoryTextSize.large => 40,
  };

  static Color colourOf(StoryTextColour colour) => switch (colour) {
    StoryTextColour.white => const Color(0xFFFFFFFF),
    StoryTextColour.amber => UColor.now,
    StoryTextColour.blue => UColor.next,
    StoryTextColour.black => const Color(0xFF000000),
  };

  static TextAlign alignOf(StoryAlign align) => switch (align) {
    StoryAlign.left => TextAlign.left,
    StoryAlign.centre => TextAlign.center,
    StoryAlign.right => TextAlign.right,
  };

  /// Only Inter is bundled, so serif and mono are asked of the phone by their
  /// generic names. Every platform has something for both; which face turns
  /// up is the phone's business, and a story is a sentence rather than a
  /// typographic artefact.
  static List<String>? _fallbackFor(StoryFont font) => switch (font) {
    StoryFont.sans => null,
    StoryFont.serif => const <String>['Georgia', 'Times New Roman', 'serif'],
    StoryFont.mono => const <String>['Menlo', 'Courier New', 'monospace'],
  };

  static TextStyle styleFor(StoryStyle style, {double scale = 1}) {
    final double size = sizeOf(style.size) * scale;
    final Color colour = colourOf(style.colour);
    return TextStyle(
      inherit: false,
      fontFamily: style.font == StoryFont.sans ? UFont.display : null,
      fontFamilyFallback: _fallbackFor(style.font),
      fontSize: size,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: size * -0.012,
      color: colour,
      // Black text is for a photo of a whiteboard; everything else is for a
      // photo of whatever was in front of the camera. Both need the opposite
      // shadow or the first bright patch swallows them.
      shadows: <Shadow>[
        Shadow(
          blurRadius: 20,
          color: style.colour == StoryTextColour.black
              ? const Color(0xCCFFFFFF)
              : const Color(0xB3000000),
        ),
      ],
    );
  }
}
