import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';
import '../../services/notifications/notification_service.dart';

/// Explains notifications in Unify's own words before Android's prompt appears.
///
/// Readme §9: the app's own explainer first, so the system prompt is a yes
/// rather than a surprise. Declining is not a dead end — the student continues
/// either way, and can turn reminders on later in Settings.
class NotificationsIntroScreen extends ConsumerWidget {
  const NotificationsIntroScreen({super.key, this.onAllow, this.onSkip});

  final VoidCallback? onAllow;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);

    return ColoredBox(
      color: UColor.bg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: USpace.screenX),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Spacer(flex: 2),
              Text(l10n.notificationsIntroTitle, style: UText.title1),
              const SizedBox(height: USpace.s12),
              Text(
                l10n.notificationsIntroBody,
                style: UText.body.copyWith(color: UColor.textSecondary),
              ),
              const SizedBox(height: USpace.s32),
              const _SummaryPreview(),
              const Spacer(flex: 3),
              UPrimaryButton(
                label: l10n.notificationsTurnOn,
                onPressed: () async {
                  final NotificationService service = ref.read(
                    notificationServiceProvider,
                  );
                  await service.requestPermission();
                  // Exact timing is a separate Android permission. Asking here,
                  // while the student is already thinking about reminders, is
                  // kinder than ambushing them later — and refusing it only
                  // means a reminder may be a few minutes late.
                  await service.requestExactAlarms();
                  onAllow?.call();
                },
              ),
              const SizedBox(height: USpace.s8),
              Center(
                child: UTextButton(
                  label: l10n.notificationsNotNow,
                  onPressed: onSkip,
                ),
              ),
              const SizedBox(height: USpace.s16),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small, honest mock of the evening summary — the same words it will send.
class _SummaryPreview extends StatelessWidget {
  const _SummaryPreview();

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return USurface(
      color: UColor.surfaceRaised,
      radius: URadius.button,
      padding: const EdgeInsets.all(USpace.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _AppGlyph(),
          const SizedBox(width: USpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.appName,
                  style: UText.caption1.copyWith(color: UColor.textTertiary),
                ),
                const SizedBox(height: USpace.s4),
                Text(l10n.notificationsIntroPreviewTitle, style: UText.headline),
                const SizedBox(height: 2),
                Text(
                  l10n.notificationsIntroPreviewBody,
                  style: UText.subheadline
                      .copyWith(color: UColor.textSecondary)
                      .tabular,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The notification's app badge: the mark, small, on its own black tile.
class _AppGlyph extends StatelessWidget {
  const _AppGlyph();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 28,
    height: 28,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: UColor.bg,
        shape: USquircle.border(8),
      ),
      child: const Center(child: _MiniMark()),
    ),
  );
}

class _MiniMark extends StatelessWidget {
  const _MiniMark();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 16,
    height: 16,
    child: CustomPaint(painter: _MarkPainter()),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Too small for the gradient to read, so the badge uses amber alone.
    final double s = size.shortestSide;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.26
      ..strokeCap = StrokeCap.round
      ..color = UColor.now;
    final double r = s * 0.3;
    final Path path = Path()
      ..moveTo(s * 0.2, s * 0.18)
      ..lineTo(s * 0.2, s * 0.5)
      ..arcToPoint(
        Offset(s * 0.8, s * 0.5),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(s * 0.8, s * 0.18);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
