import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../accent.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';

/// A text field.
///
/// Readme §4.7 rules out Material's `TextField`; `CupertinoTextField` themed to
/// this system is the sanctioned alternative, and it brings selection handles
/// and the paste toolbar with it. Everything visible is ours: a raised surface,
/// a 14px continuous corner, and an amber or blue cursor depending on mode.
class UTextField extends StatelessWidget {
  const UTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.maxLines = 1,
    this.maxLength,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.tabularFigures = false,
  });

  final TextEditingController controller;

  /// Sits above the field in secondary text. Labels inside a field disappear
  /// exactly when they are needed.
  final String? label;

  final String? hint;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final int? maxLength;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  /// Turn on for times, dates and room numbers.
  final bool tabularFigures;

  @override
  Widget build(BuildContext context) {
    final Color accent = UAccent.colorOf(context);
    final TextStyle style = tabularFigures ? UText.body.tabular : UText.body;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(left: USpace.s4, bottom: USpace.s8),
            child: Text(
              label!,
              style: UText.footnote.copyWith(color: UColor.textSecondary),
            ),
          ),
        ],
        // CupertinoTextField only accepts a BoxDecoration, which cannot be a
        // superellipse — so its own decoration is switched off and the squircle
        // is drawn around it instead, the same shape as every other surface.
        DecoratedBox(
          decoration: ShapeDecoration(
            color: UColor.surfaceRaised,
            shape: USquircle.border(URadius.input),
          ),
          child: CupertinoTextField(
            controller: controller,
            enabled: enabled,
            autofocus: autofocus,
            maxLines: maxLines,
            maxLength: maxLength,
            keyboardType: keyboardType,
            textCapitalization: textCapitalization,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            inputFormatters: inputFormatters,
            style: style.copyWith(
              color: enabled ? UColor.textPrimary : UColor.textTertiary,
            ),
            placeholder: hint,
            placeholderStyle: style.copyWith(color: UColor.textTertiary),
            cursorColor: accent,
            padding: const EdgeInsets.symmetric(
              horizontal: USpace.s16,
              vertical: USpace.s12,
            ),
            decoration: null,
          ),
        ),
      ],
    );
  }
}
