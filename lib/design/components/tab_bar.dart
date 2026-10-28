import 'dart:ui' as ui;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../accent.dart';
import '../haptics.dart';
import '../motion.dart';
import '../tokens.dart';
import '../typography.dart';

/// One destination in the bottom bar.
class UTabItem {
  const UTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;

  /// Phosphor Regular.
  final IconData icon;

  /// Phosphor Fill — the selected tab is the only place Fill is used.
  final IconData activeIcon;
}

/// The translucent bottom tab bar.
///
/// One of the three places background blur is allowed. Content scrolls behind
/// it, which is why it is translucent rather than solid.
class UTabBar extends StatelessWidget {
  const UTabBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<UTabItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final Color accent = UAccent.colorOf(context);

    final Widget bar = DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xB8000000),
        border: Border(top: BorderSide(color: UColor.hairline)),
      ),
      child: SizedBox(
        height: height + bottomInset,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _Tab(
                    item: items[i],
                    isSelected: i == index,
                    accent: accent,
                    onTap: () {
                      // The selected tab is reported too. It used to return
                      // early here, which silently swallowed the tap — so the
                      // shell's "tap the current tab to go back to the top"
                      // handler was never called at all. The haptic still only
                      // fires on an actual change; whatever handles a repeat
                      // tap decides whether that deserves one.
                      if (i != index) {
                        UHaptics.selection();
                      }
                      onSelect(i);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (reduceMotion(context)) {
      return bar;
    }
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: UBlur.sigma, sigmaY: UBlur.sigma),
        child: bar,
      ),
    );
  }
}

class _Tab extends StatefulWidget {
  const _Tab({
    required this.item,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  final UTabItem item;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> with SingleTickerProviderStateMixin {
  /// The icon settles rather than bounces.
  ///
  /// `docs/architecture.md` is spring motion, and the press language elsewhere is a scale
  /// *down* to 0.97. A tab is the one place a little lift reads as "you are
  /// here now", so this goes the other way: out to 1.12 and back on a
  /// critically damped spring, which overshoots by nothing and is finished in
  /// under a third of a second. Anything springier looks like a toy.
  late final AnimationController _settle = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  @override
  void didUpdateWidget(_Tab old) {
    super.didUpdateWidget(old);
    if (widget.isSelected && !old.isSelected) {
      _lift();
    }
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _lift() {
    if (reduceMotion(context)) {
      return;
    }
    _settle.value = 1.12;
    _settle.animateWith(
      SpringSimulation(UMotion.press, _settle.value, 1, 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color color = widget.isSelected
        ? widget.accent
        : UColor.textTertiary;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedBuilder(
              animation: _settle,
              builder: (BuildContext context, Widget? child) =>
                  Transform.scale(scale: _settle.value, child: child),
              child: Icon(
                widget.isSelected ? widget.item.activeIcon : widget.item.icon,
                size: 24,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              widget.item.label,
              style: UText.caption2.copyWith(color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
