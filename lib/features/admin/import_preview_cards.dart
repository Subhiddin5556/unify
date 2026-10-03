import 'package:flutter/widgets.dart';

import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/import/import_diff.dart';
import '../../domain/import/import_issue.dart';
import '../../l10n/app_localizations.dart';
import 'import_messages.dart';

class ImportIssueList extends StatelessWidget {
  const ImportIssueList({super.key, 
    required this.title,
    required this.issues,
    required this.isError,
  });

  final String title;
  final List<ImportIssue> issues;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return USurface(
      padding: const EdgeInsets.all(USpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isError ? UIcons.warning : UIcons.info,
                size: 16,
                color: isError ? UColor.danger : UColor.next,
              ),
              const SizedBox(width: USpace.s8),
              Text(
                title,
                style: UText.headline.copyWith(
                  color: isError ? UColor.danger : UColor.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: USpace.s12),
          // Long files produce long lists; showing the first dozen is enough to
          // get started, and the count above says how many there are in total.
          for (final ImportIssue issue in issues.take(12))
            Padding(
              padding: const EdgeInsets.only(bottom: USpace.s8),
              child: Text(
                importMessage(l10n, issue),
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class CourseDiffCard extends StatelessWidget {
  const CourseDiffCard({super.key, required this.diff});

  final CourseDiff diff;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return USurface(
      padding: const EdgeInsets.all(USpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(diff.shortName, style: UText.headline),
          const SizedBox(height: USpace.s8),
          Text(
            <String>[
              if (diff.added.isNotEmpty)
                l10n.adminPreviewAdded(diff.added.length),
              if (diff.changed.isNotEmpty)
                l10n.adminPreviewChanged(diff.changed.length),
              if (diff.removed.isNotEmpty)
                l10n.adminPreviewRemoved(diff.removed.length),
              if (diff.unchanged > 0)
                l10n.adminPreviewUnchanged(diff.unchanged),
            ].join(' · '),
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
          ),
          if (diff.orphanedChanges.isNotEmpty) ...<Widget>[
            const SizedBox(height: USpace.s8),
            Text(
              l10n.adminPreviewOrphans(diff.orphanedChanges.length),
              style: UText.footnote.copyWith(color: UColor.danger),
            ),
          ],
          for (final ChangedLesson change in diff.changed.take(6)) ...<Widget>[
            const SizedBox(height: USpace.s8),
            Text(
              '${change.after.subject} · '
              '${change.differences.map((({String field, String? before, String? after}) d) => '${d.before ?? '—'} → ${d.after ?? '—'}').join(', ')}',
              style: UText.footnote.copyWith(color: UColor.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
