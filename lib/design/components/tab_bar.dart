import 'dart:ui' as ui;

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

class _Tab extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final Color color = isSelected ? accent : UColor.textTertiary;
    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(isSelected ? item.activeIcon : item.icon, size: 24, color: color),
            const SizedBox(height: 2),
            Text(
              item.label,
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
