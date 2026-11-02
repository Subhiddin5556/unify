import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../accent.dart';
import '../icons.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';

/// A text field.
///
/// `docs/architecture.md` rules out Material's `TextField`; `CupertinoTextField` themed to
/// this system is the sanctioned alternative, and it brings selection handles
/// and the paste toolbar with it. Everything visible is ours: a raised surface,
/// a 14px continuous corner, and an amber or blue cursor depending on mode.
class UTextField extends StatefulWidget {
  const UTextField({
    super.key,
    required this.controller,
    this.focusNode,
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
    this.obscureText = false,
    this.revealLabel,
    this.hideLabel,
    this.textInputAction,
    this.autofillHints,
    this.errorText,
  });

  final TextEditingController controller;

  /// So one field can send focus to the next when the keyboard's Next is
  /// pressed — a two-field form that cannot be tabbed through is a form people
  /// mistype.
  final FocusNode? focusNode;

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

  /// A password. The field starts hidden and offers an eye to reveal it —
  /// typing a password blind on a phone keyboard is how people end up locked
  /// out of accounts that were never wrong.
  final bool obscureText;

  /// Spoken labels for the reveal button, in both of its states. Required in
  /// practice whenever [obscureText] is on: `lib/design/` holds no strings.
  final String? revealLabel;
  final String? hideLabel;

  final TextInputAction? textInputAction;

  /// What the phone's own password manager should make of this field, from
  /// [AutofillHints]. Set on both fields of a sign-in form and wrapped in an
  /// `AutofillGroup`, this is what lets the phone save the login once and fill
  /// it in afterwards — so the app never has to be the thing that remembers.
  final List<String>? autofillHints;

  /// What is wrong with what is in the field, in a few words, shown under it
  /// in the error colour — and the field's own outline takes that colour too.
  ///
  /// Under the field it belongs to rather than at the bottom of the form: on
  /// a form with more than one field, one message at the end leaves the
  /// student to work out which box it is about. Null when there is nothing
  /// wrong, and then nothing is drawn and nothing takes up room.
  final String? errorText;

  @override
  State<UTextField> createState() => _UTextFieldState();
}

class _UTextFieldState extends State<UTextField> {
  /// Hidden until asked. Kept here rather than above so a parent rebuild does
  /// not quietly re-hide what the student just revealed.
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final Color accent = UAccent.colorOf(context);
    final TextStyle style = widget.tabularFigures
        ? UText.body.tabular
        : UText.body;
    final bool obscured = widget.obscureText && _hidden;
    final bool hasError = widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.label != null) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(left: USpace.s4, bottom: USpace.s8),
            child: Text(
              widget.label!,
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
            // The same hairline the rest of the app draws, in the error
            // colour. The fill does not change: a red box is an alarm, and
            // this is a correction.
            shape: USquircle.border(
              URadius.input,
              side: hasError
                  ? const BorderSide(color: UColor.danger)
                  : BorderSide.none,
            ),
          ),
          child: CupertinoTextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            enabled: widget.enabled,
            autofocus: widget.autofocus,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            keyboardType: widget.keyboardType,
            textCapitalization: widget.textCapitalization,
            textInputAction: widget.textInputAction,
            obscureText: obscured,
            autocorrect: !widget.obscureText,
            enableSuggestions: !widget.obscureText,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            inputFormatters: widget.inputFormatters,
            autofillHints: widget.autofillHints,
            style: style.copyWith(
              color: widget.enabled ? UColor.textPrimary : UColor.textTertiary,
            ),
            placeholder: widget.hint,
            placeholderStyle: style.copyWith(color: UColor.textTertiary),
            cursorColor: accent,
            padding: const EdgeInsets.symmetric(
              horizontal: USpace.s16,
              vertical: USpace.s12,
            ),
            suffix: widget.obscureText ? _reveal(accent) : null,
            decoration: null,
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: USpace.s8, left: USpace.s4),
            child: Semantics(
              // Announced when it appears, so the reason a form did not go
              // through reaches somebody who is not looking at the field.
              liveRegion: true,
              child: Text(
                widget.errorText!,
                style: UText.footnote.copyWith(color: UColor.danger),
              ),
            ),
          ),
      ],
    );
  }

  /// 48dp of touch target inside a 56dp field, as `docs/design-system.md` requires.
  Widget _reveal(Color accent) => Semantics(
    button: true,
    label: _hidden ? widget.revealLabel : widget.hideLabel,
    child: GestureDetector(
      onTap: () => setState(() => _hidden = !_hidden),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Icon(
            _hidden ? UIcons.eye : UIcons.eyeOff,
            size: 20,
            color: accent,
          ),
        ),
      ),
    ),
  );
}
