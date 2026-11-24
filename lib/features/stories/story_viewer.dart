import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/stories/seen_stories.dart';
import '../../data/stories/stories_client.dart';
import '../../data/stories/stories_providers.dart';
import '../../design/components/pressable.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models/story.dart';
import '../../l10n/app_localizations.dart';
import 'story_text_style.dart';

/// Opens the full-screen viewer over whatever is on screen.
///
/// A route rather than a dialog, so the back gesture closes it and the system
/// bars behave; opaque, because a story is the whole screen or it is nothing.
Future<void> openStoryViewer(
  BuildContext context, {
  required List<Story> stories,
  required int initialIndex,
}) {
  if (stories.isEmpty) return Future<void>.value();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      barrierColor: UColor.bg,
      transitionDuration: UMotion.standard,
      reverseTransitionDuration: UMotion.quick,
      pageBuilder: (_, _, _) =>
          StoryViewer(stories: stories, initialIndex: initialIndex),
      transitionsBuilder: (_, Animation<double> animation, _, Widget child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class StoryViewer extends ConsumerStatefulWidget {
  const StoryViewer({
    super.key,
    required this.stories,
    required this.initialIndex,
  });

  final List<Story> stories;
  final int initialIndex;

  /// How long a story holds the screen before the next one takes over.
  static const Duration dwell = Duration(seconds: 6);

  @override
  ConsumerState<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends ConsumerState<StoryViewer> {
  late int _index = widget.initialIndex.clamp(0, widget.stories.length - 1);
  Timer? _advance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _settle();
  }

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  Story get _story => widget.stories[_index];

  /// Marks the current one watched and arms the move to the next.
  void _settle() {
    _advance?.cancel();
    final Story story = _story;
    // After the frame: this runs from initState and from setState, and a
    // provider must not be written during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref
            .read(seenStoriesProvider.notifier)
            .markSeen(
              story.id,
              stillLive: widget.stories.map((Story each) => each.id),
            ),
      );
    });
    _advance = Timer(StoryViewer.dwell, _next);
  }

  void _next() {
    if (_index >= widget.stories.length - 1) {
      _close();
      return;
    }
    setState(() => _index += 1);
    _settle();
  }

  void _previous() {
    if (_index == 0) return;
    setState(() => _index -= 1);
    _settle();
  }

  void _close() {
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  Future<void> _takeDown() async {
    final L l10n = L.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(storiesClientProvider).takeDown(_story.id);
      ref.invalidate(storiesProvider);
      if (!mounted) return;
      showUToast(context, l10n.storiesTakenDown, success: true);
      _close();
    } on StoriesFailure catch (failure) {
      if (!mounted) return;
      setState(() => _busy = false);
      showUToast(context, failure.message, isError: true);
    } on Object {
      if (!mounted) return;
      setState(() => _busy = false);
      showUToast(context, l10n.storiesTakeDownFailed, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final Story story = _story;
    final DateTime now = ref.watch(nowProvider)();
    final StoriesSession? session = ref.watch(storiesClientProvider).session;
    final bool mine =
        session != null &&
        (session.superadmin || session.code == story.authorCode);
    final EdgeInsets safe = MediaQuery.paddingOf(context);

    return ColoredBox(
      color: UColor.bg,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (story.hasPhoto) _Photo(story: story),

          // Scrims. Without them white text works only on the photo it was
          // tested against; the moment somebody posts a picture of a sunlit
          // window, the whole sentence disappears.
          const _Scrim(top: true),
          const _Scrim(top: false),

          if (story.hasText)
            Positioned(
              left: USpace.s24,
              right: USpace.s24,
              bottom: safe.bottom + 96,
              child: Text(
                story.text,
                textAlign: StoryText.alignOf(story.style.align),
                style: StoryText.styleFor(story.style),
              ),
            ),

          // The tap halves sit under the chrome so the close button wins.
          Positioned.fill(
            top: safe.top + 96,
            bottom: safe.bottom + 72,
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 38,
                  child: UPressable(
                    onTap: _previous,
                    haptic: UPressHaptic.none,
                    semanticLabel: l10n.storiesPrevious,
                    child: const SizedBox.expand(),
                  ),
                ),
                Expanded(
                  flex: 62,
                  child: UPressable(
                    onTap: _next,
                    haptic: UPressHaptic.none,
                    semanticLabel: l10n.storiesNext,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: safe.top + 12,
            left: USpace.s12,
            right: USpace.s12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Progress(count: widget.stories.length, index: _index),
                const SizedBox(height: USpace.s16),
                _Header(story: story, onClose: _close, l10n: l10n),
              ],
            ),
          ),

          Positioned(
            left: USpace.s20,
            right: USpace.s20,
            bottom: safe.bottom + 28,
            child: _Footer(
              story: story,
              now: now,
              l10n: l10n,
              onTakeDown: mine && !_busy ? _takeDown : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.story});

  final Story story;

  @override
  Widget build(BuildContext context) => Image.network(
    story.photoUrl!,
    fit: BoxFit.cover,
    gaplessPlayback: true,
    // A story that will not load still has its text, its author and its
    // countdown, so the screen is never blank — it just has no picture.
    errorBuilder: (_, _, _) => const ColoredBox(color: UColor.surface),
    loadingBuilder: (BuildContext _, Widget child, ImageChunkEvent? progress) =>
        progress == null ? child : const ColoredBox(color: UColor.surface),
  );
}

class _Scrim extends StatelessWidget {
  const _Scrim({required this.top});

  final bool top;

  @override
  Widget build(BuildContext context) => Align(
    alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
    child: IgnorePointer(
      child: Container(
        height: top ? 190 : 300,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: top ? Alignment.topCenter : Alignment.bottomCenter,
            end: top ? Alignment.bottomCenter : Alignment.topCenter,
            colors: const <Color>[Color(0xA6000000), Color(0x00000000)],
          ),
        ),
      ),
    ),
  );
}

class _Progress extends StatelessWidget {
  const _Progress({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      for (int i = 0; i < count; i++) ...<Widget>[
        if (i > 0) const SizedBox(width: 4),
        Expanded(
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              color: const Color(0x38FFFFFF),
              borderRadius: BorderRadius.circular(2),
            ),
            child: i < index
                ? Container(
                    decoration: BoxDecoration(
                      color: const Color(0xD9FFFFFF),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  )
                : i == index
                ? _Filling(key: ValueKey<int>(index))
                : null,
          ),
        ),
      ],
    ],
  );
}

/// The one segment that moves, over the same six seconds the timer runs for.
class _Filling extends StatefulWidget {
  const _Filling({super.key});

  @override
  State<_Filling> createState() => _FillingState();
}

class _FillingState extends State<_Filling>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: StoryViewer.dwell,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (BuildContext context, _) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: _controller.value,
      child: Container(
        decoration: BoxDecoration(
          color: UColor.now,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.story,
    required this.onClose,
    required this.l10n,
  });

  final Story story;
  final VoidCallback onClose;
  final L l10n;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: USpace.s8),
    child: Row(
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: UColor.surfaceRaised,
          ),
          alignment: Alignment.center,
          child: Text(
            story.authorInitials,
            style: UText.caption1.copyWith(color: UColor.textPrimary),
          ),
        ),
        const SizedBox(width: USpace.s12),
        Expanded(
          // The whole name here, the short one under the avatar on Today —
          // the same idea as a chat app: the row is a label, this is the
          // place you find out who somebody actually is.
          child: Text(
            story.authorName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: UText.subheadline.copyWith(
              color: UColor.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        UPressable(
          onTap: onClose,
          semanticLabel: l10n.storiesClose,
          child: const SizedBox(width: 44, height: 44, child: _Cross()),
        ),
      ],
    ),
  );
}

class _Cross extends StatelessWidget {
  const _Cross();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _CrossPainter(), child: const SizedBox.expand());
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = UColor.textPrimary
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final Offset centre = size.center(Offset.zero);
    const double arm = 7.5;
    canvas.drawLine(
      centre.translate(-arm, -arm),
      centre.translate(arm, arm),
      paint,
    );
    canvas.drawLine(
      centre.translate(arm, -arm),
      centre.translate(-arm, arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CrossPainter oldDelegate) => false;
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.story,
    required this.now,
    required this.l10n,
    required this.onTakeDown,
  });

  final Story story;
  final DateTime now;
  final L l10n;
  final VoidCallback? onTakeDown;

  @override
  Widget build(BuildContext context) {
    final Duration left = story.remainingAt(now);
    final String remaining = left.inMinutes < 1
        ? l10n.storiesRemainingSoon
        : l10n.storiesRemaining(_spell(left));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          remaining,
          textAlign: TextAlign.center,
          style: UText.footnote.copyWith(color: UColor.textSecondary),
        ),
        if (onTakeDown != null) ...<Widget>[
          const SizedBox(height: USpace.s12),
          UPressable(
            onTap: onTakeDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: USpace.s16,
                vertical: USpace.s8,
              ),
              child: Text(
                l10n.storiesTakeDown,
                style: UText.footnote.copyWith(color: UColor.danger),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// "4h 12m", "12m". Never "0h 12m" and never seconds: a countdown that
  /// ticks is a countdown somebody watches instead of reading the story.
  static String _spell(Duration left) {
    final int hours = left.inHours;
    final int minutes = left.inMinutes % 60;
    return hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m';
  }
}
