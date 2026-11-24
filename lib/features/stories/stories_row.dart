import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/stories/seen_stories.dart';
import '../../data/stories/stories_providers.dart';
import '../../design/components/pressable.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models/story.dart';
import '../../l10n/app_localizations.dart';
import 'story_composer.dart';
import 'story_viewer.dart';

/// The row of stories above the Today feed.
///
/// **It renders nothing at all unless there is something to show.** No
/// server, server down, nothing published, everything expired — all of those
/// are the same empty `SizedBox`, and the feed below sits exactly where it
/// sits today. An empty row with a caption would be a permanent advert for a
/// feature that is not doing anything.
class StoriesRow extends ConsumerWidget {
  const StoriesRow({super.key});

  static const double _ring = 64;
  static const double _avatar = 56;
  static const double _gap = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `.value` rather than `.when`: this provider has no error state by
    // construction — see `storiesProvider` — and loading is simply "not yet",
    // which looks the same as "nothing", which is correct.
    final Stories? stories = ref.watch(storiesProvider).value;
    if (stories == null || !stories.available) {
      return const SizedBox.shrink();
    }

    final DateTime now = ref.watch(nowProvider)();
    final List<Story> live = stories.liveAt(now);
    if (live.isEmpty && !stories.canPublish) {
      return const SizedBox.shrink();
    }

    final Set<String> seen =
        ref.watch(seenStoriesProvider).value ?? const <String>{};
    final L l10n = L.of(context);

    return Padding(
      // The row owns the space around itself, so that when it is not there
      // the space is not there either and Today is pixel-identical to the
      // screen that shipped before stories existed.
      padding: const EdgeInsets.only(top: USpace.s8, bottom: USpace.s16),
      child: SizedBox(
        height: _ring + 7 + 15,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          // Full bleed: the row runs off the right edge, which is how a row
          // says "there is more" without a chevron.
          padding: const EdgeInsets.symmetric(horizontal: USpace.screenX),
          itemCount: live.length + (stories.canPublish ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(width: _gap),
          itemBuilder: (BuildContext context, int index) {
            if (stories.canPublish && index == 0) {
              return _AddTile(l10n: l10n);
            }
            final Story story = live[index - (stories.canPublish ? 1 : 0)];
            return _StoryTile(
              story: story,
              seen: seen.contains(story.id),
              onTap: () => openStoryViewer(
                context,
                stories: live,
                initialIndex: live.indexOf(story),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StoryTile extends StatelessWidget {
  const _StoryTile({
    required this.story,
    required this.seen,
    required this.onTap,
  });

  final Story story;
  final bool seen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Amber means live and unwatched, exactly as amber means *now* on every
    // other screen. A watched story keeps its place and loses its colour.
    final Color ring = seen ? UColor.hairline : UColor.now;

    return UPressable(
      onTap: onTap,
      semanticLabel: '${story.authorShortName}. ${story.text}',
      child: SizedBox(
        width: StoriesRow._ring,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: StoriesRow._ring,
              height: StoriesRow._ring,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ring, width: 2),
              ),
              child: Center(
                child: ClipOval(
                  child: SizedBox(
                    width: StoriesRow._avatar,
                    height: StoriesRow._avatar,
                    child: _Avatar(story: story, dim: seen),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              story.authorShortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: UText.caption2.copyWith(
                color: seen ? UColor.textSecondary : UColor.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The story's own photo when it has one, because a thumbnail says more than
/// a monogram. Initials when it does not, and initials again if the photo
/// will not load — a broken-image glyph on the main screen is worse than a
/// story that looks text-only.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.story, required this.dim});

  final Story story;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final Widget initials = ColoredBox(
      color: dim ? UColor.surface : UColor.surfaceRaised,
      child: Center(
        child: Text(
          story.authorInitials,
          style: UText.headline.copyWith(
            color: dim ? UColor.textSecondary : UColor.textPrimary,
          ),
        ),
      ),
    );

    if (!story.hasPhoto) return initials;

    return Image.network(
      story.photoUrl!,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => initials,
      loadingBuilder: (
        BuildContext _,
        Widget child,
        ImageChunkEvent? progress,
      ) => progress == null ? child : initials,
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.l10n});

  final L l10n;

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: () => openStoryComposer(context),
    semanticLabel: l10n.storiesNew,
    child: SizedBox(
      width: StoriesRow._ring,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: StoriesRow._ring,
            height: StoriesRow._ring,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: UColor.surface,
            ),
            child: const Center(child: _Plus()),
          ),
          const SizedBox(height: 7),
          Text(
            l10n.storiesAdd,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: UText.caption2.copyWith(color: UColor.textSecondary),
          ),
        ],
      ),
    ),
  );
}

class _Plus extends StatelessWidget {
  const _Plus();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(20, 20), painter: _PlusPainter());
}

class _PlusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = UColor.textPrimary
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final double half = size.width / 2;
    canvas.drawLine(Offset(half, 0), Offset(half, size.height), paint);
    canvas.drawLine(Offset(0, half), Offset(size.width, half), paint);
  }

  @override
  bool shouldRepaint(_PlusPainter oldDelegate) => false;
}
