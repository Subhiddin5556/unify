import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../haptics.dart';
import '../motion.dart';
import '../tokens.dart';
import '../typography.dart';
import 'checkmark.dart';

/// How the code field is feeling.
enum UCodeStatus {
  idle,

  /// The code was rejected: the boxes shake and an error haptic fires.
  error,

  /// The code was accepted: the boxes fill amber one by one and a checkmark
  /// draws itself.
  accepted,
}

/// Strips a typed or pasted code down to what a code can contain.
///
/// Spaces and dashes are ignored and everything is uppercased, so a student can
/// paste `cs-2a 26` from a message and it just works.
class UCodeFormatter extends TextInputFormatter {
  const UCodeFormatter({required this.maxLength});

  final int maxLength;

  static final RegExp _disallowed = RegExp('[^A-Z0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String cleaned = newValue.text
        .toUpperCase()
        .replaceAll(_disallowed, '');
    final String clamped = cleaned.length > maxLength
        ? cleaned.substring(0, maxLength)
        : cleaned;
    return TextEditingValue(
      text: clamped,
      selection: TextSelection.collapsed(offset: clamped.length),
    );
  }
}

/// The code field on the welcome screen.
///
/// Six boxes for a course code. Type a seventh character and they **merge into
/// one wide field** that holds up to 32 — which is how an admin gets in. A
/// student never types a seventh character, so they never learn it exists.
class UCodeInput extends StatefulWidget {
  const UCodeInput({
    super.key,
    required this.controller,
    this.status = UCodeStatus.idle,
    this.onSubmitted,
    this.autofocus = true,
  });

  final TextEditingController controller;
  final UCodeStatus status;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// A course code is exactly this long.
  static const int courseCodeLength = 6;

  /// The longest an admin code can be.
  static const int maxLength = 32;

  @override
  State<UCodeInput> createState() => _UCodeInputState();
}

class _UCodeInputState extends State<UCodeInput>
    with TickerProviderStateMixin {
  final FocusNode _focus = FocusNode();

  late final AnimationController _morph = AnimationController(
    vsync: this,
    duration: UMotion.standard,
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: _fillTotal,
  );

  /// Each box lights 40ms after the one before, over a 200ms ramp.
  static const int _stepMs = 40;
  static const int _rampMs = 200;
  static const Duration _fillTotal = Duration(
    milliseconds: _stepMs * UCodeInput.courseCodeLength + _rampMs,
  );

  static const double _gap = USpace.s8;
  static const double _boxHeight = 60;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _morph.value = _isLong ? 1 : 0;
    // Built already accepted (the gallery, a restored route): show the finished
    // state rather than a half-drawn one. No haptic — nothing just happened.
    if (widget.status == UCodeStatus.accepted) {
      _fill.value = 1;
    }
  }

  @override
  void didUpdateWidget(UCodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
    if (oldWidget.status != widget.status) {
      _onStatusChanged();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focus.dispose();
    _morph.dispose();
    _shake.dispose();
    _fill.dispose();
    super.dispose();
  }

  String get _text => widget.controller.text;
  bool get _isLong => _text.length > UCodeInput.courseCodeLength;

  void _onTextChanged() {
    final double target = _isLong ? 1 : 0;
    if (_morph.value != target && !_morph.isAnimating) {
      if (reduceMotion(context)) {
        _morph.value = target;
      } else {
        _morph.animateTo(target, curve: UMotion.easeOut);
      }
    }
    setState(() {});
  }

  void _onStatusChanged() {
    switch (widget.status) {
      case UCodeStatus.error:
        UHaptics.error();
        _focus.requestFocus();
        if (!reduceMotion(context)) {
          _shake.forward(from: 0);
        }
      case UCodeStatus.accepted:
        UHaptics.success();
        _focus.unfocus();
        _fill.forward(from: 0);
      case UCodeStatus.idle:
        _fill.value = 0;
    }
  }

  /// How lit box [index] is, 0 to 1.
  double _fillProgress(int index) {
    final double elapsedMs = _fill.value * _fillTotal.inMilliseconds;
    return ((elapsedMs - index * _stepMs) / _rampMs).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_morph, _shake, _fill]),
      builder: (BuildContext context, _) {
        // A damped shake: four swings, each smaller than the last.
        final double shake = _shake.isAnimating || _shake.value > 0
            ? math.sin(_shake.value * math.pi * 4) *
                  10 *
                  (1 - _shake.value)
            : 0.0;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: _buildField(context),
        );
      },
    );
  }

  Widget _buildField(BuildContext context) {
    return SizedBox(
      height: _boxHeight,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Once the boxes are lit, the characters hand over to the checkmark
          // rather than sharing the space with it.
          final double confirmed = widget.status == UCodeStatus.accepted
              ? ((_fill.value - 0.7) / 0.3).clamp(0.0, 1.0)
              : 0.0;
          final double m = _morph.value;
          // Accepting also closes the boxes into one bar. The checkmark is
          // black, and so are the gaps, so drawing it across six separate boxes
          // would cut it into pieces.
          final double merge = math.max(m, confirmed);
          final double gap = _gap * (1 - merge);
          final double boxWidth =
              (constraints.maxWidth - gap * (UCodeInput.courseCodeLength - 1)) /
              UCodeInput.courseCodeLength;

          return Stack(
            children: <Widget>[
              // The boxes. As `m` goes to 1 the gaps close and the inner corners
              // square off, so six boxes become one field. Once fully merged a
              // single box is drawn instead: six adjacent superellipses leave
              // sub-pixel seams where they meet, which reads as a segmented bar.
              if (merge >= 1)
                Positioned.fill(
                  child: _Box(
                    radius: const BorderRadius.all(
                      Radius.circular(URadius.input),
                    ),
                    isActive: false,
                    fill: _fillProgress(UCodeInput.courseCodeLength - 1),
                  ),
                )
              else
                for (int i = 0; i < UCodeInput.courseCodeLength; i++)
                  Positioned(
                    left: i * (boxWidth + gap),
                    width: boxWidth,
                    top: 0,
                    bottom: 0,
                    child: _Box(
                      radius: _radiusFor(i, merge),
                      isActive: m == 0 && _isActiveBox(i),
                      fill: _fillProgress(i),
                    ),
                  ),
              // Characters: one per box when collapsed, one run of text when
              // merged. They cross-fade so neither pops.
              if (m < 1)
                Opacity(
                  opacity: (1 - m) * (1 - confirmed),
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < UCodeInput.courseCodeLength; i++)
                        Expanded(
                          child: Center(
                            child: Text(
                              i < _text.length ? _text[i] : '',
                              style: _charStyle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (m > 0)
                Opacity(
                  opacity: m * (1 - confirmed),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: USpace.s16,
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_text, style: _charStyle, maxLines: 1),
                      ),
                    ),
                  ),
                ),
              if (confirmed > 0)
                Positioned.fill(
                  child: Opacity(
                    opacity: confirmed,
                    child: const Center(
                      child: UCheckmark(size: 40, strokeWidth: 4),
                    ),
                  ),
                ),
              // The real field: invisible, full-bleed, so a tap anywhere opens
              // the keyboard and a long-press offers paste.
              Positioned.fill(child: _HiddenField(focus: _focus, widget: widget)),
            ],
          );
        },
      ),
    );
  }

  bool _isActiveBox(int index) {
    final int cursor = math.min(
      _text.length,
      UCodeInput.courseCodeLength - 1,
    );
    return _focus.hasFocus && index == cursor;
  }

  /// Outer corners keep their radius; inner ones square off as the boxes merge.
  BorderRadius _radiusFor(int index, double morph) {
    const double r = URadius.input;
    final double inner = r * (1 - morph);
    final bool isFirst = index == 0;
    final bool isLast = index == UCodeInput.courseCodeLength - 1;
    return BorderRadius.horizontal(
      left: Radius.circular(isFirst ? r : inner),
      right: Radius.circular(isLast ? r : inner),
    );
  }

  TextStyle get _charStyle => TextStyle(
    inherit: false,
    fontFamily: UFont.display,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: widget.status == UCodeStatus.accepted
        ? UColor.onBrand
        : UColor.textPrimary,
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );
}

/// One box. It draws [RoundedSuperellipseBorder] directly rather than going
/// through [USquircle], because merging needs per-corner radii.
class _Box extends StatelessWidget {
  const _Box({
    required this.radius,
    required this.isActive,
    required this.fill,
  });

  final BorderRadius radius;
  final bool isActive;

  /// 0 = resting surface, 1 = filled amber (a code was accepted).
  final double fill;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: Color.lerp(UColor.surfaceRaised, UColor.now, fill),
      shape: RoundedSuperellipseBorder(
        borderRadius: radius,
        side: isActive
            ? const BorderSide(color: UColor.now, width: 1.5)
            : BorderSide.none,
      ),
    ),
  );
}

/// The actual text field. Transparent, because the boxes above are the UI.
class _HiddenField extends StatelessWidget {
  const _HiddenField({required this.focus, required this.widget});

  final FocusNode focus;
  final UCodeInput widget;

  @override
  Widget build(BuildContext context) {
    const Color invisible = Color(0x00000000);
    return EditableText(
      controller: widget.controller,
      focusNode: focus,
      autofocus: widget.autofocus,
      style: const TextStyle(inherit: false, color: invisible, fontSize: 26),
      cursorColor: invisible,
      backgroundCursorColor: invisible,
      selectionColor: invisible,
      showCursor: false,
      enableSuggestions: false,
      autocorrect: false,
      textAlign: TextAlign.center,
      textCapitalization: TextCapitalization.characters,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      onSubmitted: widget.onSubmitted,
      inputFormatters: const <TextInputFormatter>[
        UCodeFormatter(maxLength: UCodeInput.maxLength),
      ],
    );
  }
}
