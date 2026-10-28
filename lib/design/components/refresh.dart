import 'package:flutter/cupertino.dart'
    show
        CupertinoActivityIndicator,
        CupertinoSliverRefreshControl,
        RefreshIndicatorMode;
import 'package:flutter/widgets.dart';

import '../tokens.dart';

/// Pull down to sync.
///
/// `CupertinoSliverRefreshControl` rather than Material's `RefreshIndicator`,
/// which `docs/design-system.md` rules out along with the rest of stock Material — and
/// which would draw a circular blue spinner in the middle of a black screen.
/// This one is a quiet activity indicator in the space the pull opens up.
///
/// It is a sliver, so it goes at the top of a `CustomScrollView`'s slivers.
class URefreshControl extends StatelessWidget {
  const URefreshControl({super.key, required this.onRefresh});

  /// Awaited: the control stays down until the sync finishes, which is the
  /// whole feedback a pull gives.
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => CupertinoSliverRefreshControl(
    onRefresh: onRefresh,
    builder:
        (
          BuildContext context,
          RefreshIndicatorMode mode,
          double pulled,
          double threshold,
          double indicator,
        ) => Center(
          child: Opacity(
            opacity: (pulled / threshold).clamp(0.0, 1.0),
            child: const Padding(
              padding: EdgeInsets.only(top: USpace.s16),
              child: CupertinoActivityIndicator(color: UColor.textSecondary),
            ),
          ),
        ),
  );
}
