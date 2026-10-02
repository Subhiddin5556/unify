import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Shown straight after a course code is accepted, but only when the course
/// actually splits into subgroups.
class SubgroupScreen extends ConsumerStatefulWidget {
  const SubgroupScreen({super.key, this.onDone});

  final VoidCallback? onDone;

  @override
  ConsumerState<SubgroupScreen> createState() => _SubgroupScreenState();
}

class _SubgroupScreenState extends ConsumerState<SubgroupScreen> {
  int _selected = Subgroup.all;

  Future<void> _continue() async {
    await ref.read(sessionProvider.notifier).chooseSubgroup(_selected);
    if (mounted) {
      widget.onDone?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return ColoredBox(
      color: UColor.bg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: USpace.screenX),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: USpace.s56),
              Text(l10n.subgroupTitle, style: UText.title1),
              const SizedBox(height: USpace.s8),
              Text(
                l10n.subgroupSubtitle,
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
              ),
              const SizedBox(height: USpace.s32),
              UListSection(
                children: <Widget>[
                  for (final (int value, String label) option
                      in <(int, String)>[
                        (Subgroup.all, l10n.subgroupWhole),
                        (1, l10n.subgroupNumbered(1)),
                        (2, l10n.subgroupNumbered(2)),
                      ])
                    UListRow(
                      label: option.$2,
                      onTap: () => setState(() => _selected = option.$1),
                      showChevron: false,
                      trailing: option.$1 == _selected
                          ? const Icon(
                              UIcons.check,
                              size: 20,
                              color: UColor.now,
                            )
                          : const SizedBox(width: 20),
                    ),
                ],
              ),
              const Spacer(),
              UPrimaryButton(label: l10n.actionContinue, onPressed: _continue),
              const SizedBox(height: USpace.s24),
            ],
          ),
        ),
      ),
    );
  }
}
