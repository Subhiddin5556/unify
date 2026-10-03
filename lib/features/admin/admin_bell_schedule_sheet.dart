import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/date_picker.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// The bell schedule, edited whole.
///
/// The lesson editor offers these periods so an admin rarely types a time, and
/// the importer warns when a lesson matches none of them.
Future<void> showBellScheduleSheet(BuildContext context) => showUSheet<void>(
  context,
  title: L.of(context).adminBellSchedule,
  builder: (BuildContext sheet) => const BellScheduleEditor(),
);

class BellScheduleEditor extends ConsumerStatefulWidget {
  const BellScheduleEditor({super.key});

  @override
  ConsumerState<BellScheduleEditor> createState() =>
      BellScheduleEditorState();
}

class BellScheduleEditorState extends ConsumerState<BellScheduleEditor> {
  List<BellPeriod> _periods = const <BellPeriod>[];
  bool _loaded = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<BellPeriod> periods = await ref
        .read(adminRepositoryProvider)
        .bellPeriods();
    if (mounted) {
      setState(() {
        _periods = periods;
        _loaded = true;
      });
    }
  }

  Future<void> _editTime(int index, {required bool isStart}) async {
    final BellPeriod period = _periods[index];
    final LocalTime current = isStart ? period.start : period.end;
    final Duration? picked = await showUTimePicker(
      context,
      initial: Duration(hours: current.hour, minutes: current.minute),
      title: isStart
          ? L.of(context).adminFieldStart
          : L.of(context).adminFieldEnd,
    );
    if (picked == null || !mounted) {
      return;
    }
    final LocalTime value = LocalTime.fromMinutes(picked.inMinutes);
    setState(() {
      _periods = List<BellPeriod>.of(_periods)
        ..[index] = BellPeriod(
          number: period.number,
          start: isStart ? value : period.start,
          end: isStart ? period.end : value,
        );
    });
  }

  /// Walks through the start, then the end.
  Future<void> _editPeriod(int index) async {
    await _editTime(index, isStart: true);
    if (mounted) {
      await _editTime(index, isStart: false);
    }
  }

  void _addPeriod() {
    final BellPeriod? last = _periods.isEmpty ? null : _periods.last;
    // A new period starts ten minutes after the last one ends, which is what
    // a bell schedule almost always does.
    final LocalTime start =
        last?.end.plusMinutes(10) ?? const LocalTime(8, 0);
    setState(() {
      _periods = <BellPeriod>[
        ..._periods,
        BellPeriod(
          number: (last?.number ?? 0) + 1,
          start: start,
          end: start.plusMinutes(80),
        ),
      ];
    });
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final L l10n = L.of(context);
    await ref.read(adminRepositoryProvider).setBellPeriods(_periods);
    invalidateAdminData(ref);
    if (mounted) {
      Navigator.of(context).pop();
      showUToast(context, l10n.adminBellSaved, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UListSection(
              children: <Widget>[
                for (int i = 0; i < _periods.length; i++)
                  UListRow(
                    label: l10n.adminBellPeriod(_periods[i].number),
                    value:
                        '${_periods[i].start.format()}–'
                        '${_periods[i].end.format()}',
                    // Both times, in order. Hiding the end time behind a
                    // long-press would be a gesture nobody discovers.
                    onTap: () => _editPeriod(i),
                  ),
              ],
            ),
            const SizedBox(height: USpace.s16),
            USecondaryButton(
              label: l10n.adminAddPeriod,
              onPressed: _busy ? null : _addPeriod,
            ),
            const SizedBox(height: USpace.s20),
            UPrimaryButton(
              label: l10n.actionSave,
              busy: _busy,
              onPressed: _busy ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
