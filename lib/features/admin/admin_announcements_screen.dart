import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import 'admin_announcement_sheet.dart';

/// Everything already sent, so it can be corrected or withdrawn.
///
/// Announcements were write-once: a typo stayed a typo, and one sent to the
/// wrong course stayed in those students' feeds for good. The only remedy was
/// another announcement correcting the first, which leaves both. There was also
/// nowhere in the app that simply listed what had been sent.
class AdminAnnouncementsScreen extends ConsumerStatefulWidget {
  const AdminAnnouncementsScreen({super.key});

  @override
  ConsumerState<AdminAnnouncementsScreen> createState() =>
      _AdminAnnouncementsScreenState();
}

class _AdminAnnouncementsScreenState
    extends ConsumerState<AdminAnnouncementsScreen> {
  List<Announcement>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<Announcement> items = await ref
        .read(adminRepositoryProvider)
        .announcements();
    if (mounted) {
      setState(() => _items = items);
    }
  }

  Future<void> _open(BuildContext context, Announcement? existing) async {
    await showAnnouncementSheet(context, ref, existing: existing);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final List<Announcement> items = _items ?? const <Announcement>[];
    final DateFormat date = DateFormat.MMMd(
      Localizations.localeOf(context).toString(),
    );

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminAnnouncements,
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s8,
              USpace.screenX,
              USpace.s40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                if (_items != null && items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: USpace.s40),
                    child: Center(
                      child: Text(
                        l10n.adminNoAnnouncements,
                        style: UText.title3,
                      ),
                    ),
                  )
                else
                  UListSection(
                    children: <Widget>[
                      for (final Announcement item in items)
                        UListRow(
                          label: item.title,
                          // Who it went to and when, so a misdirected one is
                          // visible without opening it.
                          value: '${_audience(l10n, item)} · '
                              '${date.format(item.createdAt)}',
                          onTap: () => _open(context, item),
                        ),
                    ],
                  ),
                const SizedBox(height: USpace.s20),
                UPrimaryButton(
                  label: l10n.adminNewAnnouncement,
                  onPressed: () => _open(context, null),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _audience(L l10n, Announcement item) {
    final List<String>? ids = item.courseIds;
    return ids == null || ids.isEmpty
        ? l10n.adminAnnouncementEveryone
        : l10n.adminAnnouncementCourses(ids.length);
  }
}
