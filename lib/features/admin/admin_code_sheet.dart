import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/code.dart';
import '../../l10n/app_localizations.dart';

/// Changes the admin code.
///
/// Readme §11: at least twelve characters, and changing it signs out every
/// other admin device.
Future<void> showAdminCodeSheet(BuildContext context) => showUSheet<void>(
  context,
  title: L.of(context).adminChangeAdminCode,
  builder: (BuildContext sheet) => const AdminCodeForm(),
);

class AdminCodeForm extends ConsumerStatefulWidget {
  const AdminCodeForm({super.key});

  @override
  ConsumerState<AdminCodeForm> createState() => AdminCodeFormState();
}

class AdminCodeFormState extends ConsumerState<AdminCodeForm> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  bool get _canSave =>
      !_busy && UnifyCode.couldBeAdminCode(UnifyCode.normalize(_code.text));

  Future<void> _save() async {
    setState(() => _busy = true);
    final L l10n = L.of(context);
    await ref.read(adminRepositoryProvider).setAdminCode(_code.text);
    if (mounted) {
      Navigator.of(context).pop();
      showUToast(context, l10n.adminAdminCodeChanged);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          UTextField(
            controller: _code,
            label: l10n.adminNewAdminCode,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: USpace.s8),
          Text(
            l10n.adminAdminCodeRule,
            style: UText.footnote.copyWith(color: UColor.textTertiary),
          ),
          const SizedBox(height: USpace.s24),
          UPrimaryButton(
            label: l10n.actionSave,
            busy: _busy,
            onPressed: _canSave ? _save : null,
          ),
        ],
      ),
    );
  }
}


/// The bell schedule, edited whole.
///
/// It is six or seven rows that change once a decade, so there is no per-row
/// save: adjust the times, press save, and the whole schedule is replaced.
