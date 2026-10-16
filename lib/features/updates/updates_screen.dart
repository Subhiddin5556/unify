import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/linked_text.dart';
import '../../design/components/refresh.dart';
import '../../design/components/toast.dart';
import '../../design/illustrations/illustrations.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// What the university has published, newest first.
///
/// The portal has no announcements call yet, so this screen tells the truth
/// about that: "Not available yet" when the endpoint is missing, "Nothing new"
/// when it exists and nobody has posted. Those are different facts and a
/// student should not have to guess which one they are looking at.
class UpdatesScreen extends ConsumerWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final Announcements updates =
        ref.watch(announcementsProvider).value ?? const Announcements();

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.updatesTitle,
        slivers: <Widget>[
          URefreshControl(
            onRefresh: () async {
              ref.invalidate(announcementsProvider);
              await ref.read(announcementsProvider.future);
            },
          ),
          if (updates.isEmpty)
            SliverToBoxAdapter(
              child: _Empty(available: updates.available, l10n: l10n),
            )
          else
            SliverPadding(
              padding: EdgeInsets.only(
                left: USpace.screenX,
                right: USpace.screenX,
                bottom: MediaQuery.paddingOf(context).bottom + USpace.s24,
              ),
              sliver: SliverList.separated(
                itemCount: updates.posts.length,
                separatorBuilder: (BuildContext context, int _) =>
                    const SizedBox(height: USpace.s12),
                itemBuilder: (BuildContext context, int index) =>
                    _Post(post: updates.posts[index], l10n: l10n),
              ),
            ),
        ],
      ),
    );
  }
}

class _Post extends StatelessWidget {
  const _Post({required this.post, required this.l10n});

  final Announcement post;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: UColor.surface,
        shape: USquircle.border(URadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (_meta(locale) case final String meta) ...<Widget>[
              Text(
                meta,
                style: UText.caption1.copyWith(color: UColor.textTertiary),
              ),
              const SizedBox(height: USpace.s4),
            ],
            if (post.title.isNotEmpty) ...<Widget>[
              Text(post.title, style: UText.headline),
              const SizedBox(height: USpace.s8),
            ],
            if (post.body.isNotEmpty)
              ULinkedText(
                text: post.body,
                pattern: Announcement.linkPattern,
                style: UText.body.copyWith(color: UColor.textSecondary),
                onTap: (String url) => _open(context, url, l10n),
              ),
          ],
        ),
      ),
    );
  }

  /// "Dean's office · 14 October", with whichever half the portal gave us.
  String? _meta(String locale) {
    final DateTime? at = post.postedAt;
    final String? who = post.author;
    final String? when = at == null
        ? null
        : DateFormat('d MMMM', locale).format(at);
    final List<String> parts = <String>[?who, ?when];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// Out to the phone's browser, not into a web view.
  Future<void> _open(BuildContext context, String url, L l10n) async {
    final Uri? uri = Uri.tryParse(url);
    final bool opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showUToast(context, l10n.updatesLinkFailed, isError: true);
    }
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.available, required this.l10n});

  /// False when the portal has no announcements endpoint at all.
  final bool available;

  final L l10n;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: USpace.screenX,
      vertical: USpace.s40,
    ),
    child: Column(
      children: <Widget>[
        const UIllustration.sun(),
        const SizedBox(height: USpace.s16),
        Text(
          available ? l10n.updatesEmptyTitle : l10n.updatesUnavailableTitle,
          style: UText.title3,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: USpace.s8),
        Text(
          available ? l10n.updatesEmptyBody : l10n.updatesUnavailableBody,
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
