import 'package:flutter/widgets.dart';

import '../../design/components/large_title_scaffold.dart';
import '../../design/tokens.dart';
import 'components.dart';
import 'foundations.dart';

/// Every component, in every state, on one scrollable page.
///
/// Readme §4.8 asks for this so the design can be reviewed as a system rather
/// than screen by screen — and it is the fastest way to catch a component that
/// has drifted off the grid. Demo mode only; it is not reachable from the app.
class DesignGallery extends StatelessWidget {
  const DesignGallery({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: UColor.bg,
    child: ULargeTitleScaffold(
      title: 'Design',
      slivers: <Widget>[
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.s24,
            USpace.screenX,
            USpace.s56,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                GalleryFoundations(),
                GalleryComponents(),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
