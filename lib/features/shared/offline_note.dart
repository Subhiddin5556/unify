import 'package:flutter/widgets.dart';

import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';

/// "Offline · updated 2 h ago".
///
/// `docs/architecture.md` asks for this to be quiet, and it is: tertiary text, no colour, no
/// banner, no dismiss button. Being offline is not an error — the timetable on
/// screen is still almost certainly right.
class OfflineNote extends StatelessWidget {
  const OfflineNote({super.key, required this.syncedAt, required this.now});

  final DateTime? syncedAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.s12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(UIcons.offline, size: 14, color: UColor.textTertiary),
          const SizedBox(width: USpace.s8),
          Flexible(
            child: Text(
              _label(l10n),
              style: UText.footnote.copyWith(color: UColor.textTertiary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _label(L l10n) {
    final DateTime? at = syncedAt;
    if (at == null) {
      return l10n.offlineUnknown;
    }
    final Duration ago = now.difference(at);
    if (ago.inMinutes < 1) {
      return l10n.offlineJustNow;
    }
    if (ago.inMinutes < 60) {
      return l10n.offlineMinutes(ago.inMinutes);
    }
    if (ago.inHours < 24) {
      return l10n.offlineHours(ago.inHours);
    }
    return l10n.offlineDays(ago.inDays);
  }
}
