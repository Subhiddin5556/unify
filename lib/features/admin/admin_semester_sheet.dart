import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/date_picker.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/segmented_control.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Edits the semester: its name, its dates, and which parity week one has.
///
/// Everything in the app hangs off this — odd and even weeks, the "not started"
/// and "ended" states, the week number on Today — so it is the first thing an
/// admin sets up and almost the last thing they ever touch.
Future<void> showSemesterSheet(BuildContext context) => showUSheet<void>(
  context,
  title: L.of(context).adminSemester,
  builder: (BuildContext sheet) => const SemesterForm(),
);

class SemesterForm extends ConsumerStatefulWidget {
  const SemesterForm({super.key});

  @override
  ConsumerState<SemesterForm> createState() => SemesterFormState();
}

class SemesterFormState extends ConsumerState<SemesterForm> {
  final TextEditingController _name = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  bool _week1IsOdd = true;
  String _id = '';
  bool _busy = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final Semester? semester = await ref
        .read(adminRepositoryProvider)
        .currentSemester();
    if (!mounted) {
      return;
    }
    setState(() {
      _loaded = true;
      if (semester != null) {
        _id = semester.id;
        _name.text = semester.name;
        _start = semester.startDate;
        _end = semester.endDate;
        _week1IsOdd = semester.week1IsOdd;
      }
    });
  }

  Future<void> _save() async {
    final DateTime? start = _start;
    final DateTime? end = _end;
    if (start == null || end == null) {
      return;
    }
    setState(() => _busy = true);
    await ref
        .read(adminRepositoryProvider)
        .upsertSemester(
          Semester(
            id: _id,
            name: _name.text.trim(),
            startDate: start,
            endDate: end,
            week1IsOdd: _week1IsOdd,
          ),
        );
    invalidateAdminData(ref);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final DateFormat format = DateFormat('d MMM y', locale);

    if (!_loaded) {
      return const SizedBox(height: 120);
    }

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
            controller: _name,
            label: l10n.adminSemesterName,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: USpace.s16),
          UListSection(
            children: <Widget>[
              UListRow(
                label: l10n.adminSemesterStart,
                value: _start == null ? null : format.format(_start!),
                onTap: () async {
                  final DateTime? picked = await showUDatePicker(
                    context,
                    initial: _start ?? DateTime.now(),
                    title: l10n.adminSemesterStart,
                  );
                  if (picked != null) {
                    setState(() => _start = picked);
                  }
                },
              ),
              UListRow(
                label: l10n.adminSemesterEnd,
                value: _end == null ? null : format.format(_end!),
                onTap: () async {
                  final DateTime? picked = await showUDatePicker(
                    context,
                    initial: _end ?? DateTime.now(),
                    title: l10n.adminSemesterEnd,
                  );
                  if (picked != null) {
                    setState(() => _end = picked);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: USpace.s16),
          Text(
            l10n.adminWeek1Parity,
            style: UText.footnote.copyWith(color: UColor.textSecondary),
          ),
          const SizedBox(height: USpace.s8),
          USegmentedControl<bool>(
            segments: <({bool value, String label})>[
              (value: true, label: l10n.parityOdd),
              (value: false, label: l10n.parityEven),
            ],
            value: _week1IsOdd,
            onChanged: (bool v) => setState(() => _week1IsOdd = v),
          ),
          const SizedBox(height: USpace.s24),
          UPrimaryButton(
            label: l10n.actionSave,
            busy: _busy,
            onPressed:
                _name.text.trim().isEmpty || _start == null || _end == null
                ? null
                : _save,
          ),
        ],
      ),
    );
  }
}
