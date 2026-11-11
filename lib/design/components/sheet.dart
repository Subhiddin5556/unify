import 'dart:ui' as ui;

import 'package:flutter/material.dart' show showModalBottomSheet;
import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../squircle.dart';
import '../tokens.dart';
import '../typography.dart';

/// Shows a Unify bottom sheet.
///
/// `showModalBottomSheet` is used only as plumbing — route, barrier, drag — with
/// every Material visual switched off. What the user sees is drawn here:
/// continuous 28px top corners, a grabber, and the one place besides the tab bar
/// where background blur is allowed.
Future<T?> showUSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: const Color(0x00000000),
    barrierColor: const Color(0x99000000),
    elevation: 0,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    builder: (BuildContext context) => _USheet(
      title: title,
      child: Builder(builder: builder),
    ),
  );
}

class _USheet extends StatelessWidget {
  const _USheet({required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final Widget surface = DecoratedBox(
      decoration: ShapeDecoration(
        color: UBlur.scrim(UColor.surface),
        shape: USquircle.top(URadius.sheetTop),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          // Leaves room for the on-screen keyboard when the sheet holds a field.
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const _Grabber(),
              if (title != null) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    USpace.s20,
                    USpace.s4,
                    USpace.s20,
                    USpace.s16,
                  ),
                  // Centred, which is invisible on the one-line titles the
                  // pickers use and is the whole difference on a title that
                  // wraps: the sign-out question is two lines, and two
                  // left-aligned lines inside a centred block read as a
                  // mistake.
                  child: Text(
                    title!,
                    style: UText.title2,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              Flexible(child: child),
              const SizedBox(height: USpace.s8),
            ],
          ),
        ),
      ),
    );

    return ClipRSuperellipse(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(URadius.sheetTop),
      ),
      child: reduceMotion(context)
          ? ColoredBox(color: UColor.surface, child: surface)
          : BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: UBlur.sigma,
                sigmaY: UBlur.sigma,
              ),
              child: surface,
            ),
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: USpace.s8),
    child: Container(
      width: 36,
      height: 5,
      decoration: BoxDecoration(
        color: UColor.surfaceHighest,
        borderRadius: BorderRadius.circular(2.5),
      ),
    ),
  );
}
