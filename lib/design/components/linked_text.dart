import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../accent.dart';
import '../typography.dart';

/// Body text with any URL in it made tappable.
///
/// A post from the dean's office is plain text with a link in the middle of a
/// sentence, so the link has to be found in the text rather than carried
/// beside it. Everything else is left alone: no markdown, no HTML, no web
/// view — the URL opens in the phone's own browser, where the address bar is
/// visible and the student can see where they have been sent.
///
/// Links are drawn in the accent colour and underlined. Underlined because
/// colour alone is not a signal to someone who cannot see it, which is the
/// same reason the lesson rows carry a glyph rather than a dot.
class ULinkedText extends StatelessWidget {
  const ULinkedText({
    super.key,
    required this.text,
    required this.pattern,
    required this.onTap,
    this.style,
  });

  final String text;

  /// What counts as a link. Passed in so the domain owns the definition and
  /// `lib/design/` stays free of it.
  final RegExp pattern;

  final ValueChanged<String> onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final TextStyle base = style ?? UText.body;
    final List<InlineSpan> spans = <InlineSpan>[];
    int at = 0;

    for (final RegExpMatch match in pattern.allMatches(text)) {
      if (match.start > at) {
        spans.add(TextSpan(text: text.substring(at, match.start)));
      }
      final String url = match.group(0)!;
      spans.add(
        TextSpan(
          text: url,
          style: base.copyWith(
            color: UAccent.color,
            decoration: TextDecoration.underline,
            decorationColor: UAccent.color,
          ),
          recognizer: TapGestureRecognizer()..onTap = () => onTap(url),
        ),
      );
      at = match.end;
    }
    if (at < text.length) {
      spans.add(TextSpan(text: text.substring(at)));
    }

    return Text.rich(TextSpan(style: base, children: spans));
  }
}
