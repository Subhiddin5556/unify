import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/date_picker.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/segmented_control.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/code.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import 'admin_history_screen.dart';

/// Everything an admin sets up once and rarely touches again.
class AdminMoreScreen extends ConsumerWidget {
  const AdminMoreScreen({super.key, this.onExit});

  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminTabMore,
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
                UListSection(
                  children: <Widget>[
                    UListRow(
                      label: l10n.adminSemester,
                      onTap: () => _editSemester(context, ref),
                    ),
                    UListRow(
                      label: l10n.adminHolidays,
                      onTap: () => _editHolidays(context, ref),
                    ),
                    UListRow(
                      label: l10n.adminBellSchedule,
                      onTap: () => _showBellSchedule(context, ref),
                    ),
                    UListRow(
                      label: l10n.adminHistory,
                      onTap: () => Navigator.of(context).push<void>(
                        PageRouteBuilder<void>(
                          pageBuilder: (_, _, _) => const AdminHistoryScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: USpace.s32),
                UListSection(
                  children: <Widget>[
                    UListRow(
                      label: l10n.adminImportGetTemplate,
                      showChevron: false,
                      onTap: () => _shareTemplate(context),
                    ),
                    UListRow(
                      label: l10n.adminChangeAdminCode,
                      onTap: () => _changeAdminCode(context, ref),
                    ),
                  ],
                ),
                const SizedBox(height: USpace.s32),
                UListSection(
                  children: <Widget>[
                    UListRow(
                      label: l10n.adminExit,
                      destructive: true,
                      showChevron: false,
                      onTap: () async {
                        await ref
                            .read(sessionProvider.notifier)
                            .exitAdminMode();
                        onExit?.call();
                      },
                    ),
                  ],
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  /// Shares the real `.xlsx` template.
  ///
  /// It ships as an asset, and sharing needs a file on disk, so it is written
  /// into the temporary directory first. Readme §8: the second sheet explains
  /// every column, which is why the file is worth sharing rather than a list of
  /// column names.
  Future<void> _shareTemplate(BuildContext context) async {
    final L l10n = L.of(context);
    const String asset = 'templates/unify-timetable-template.xlsx';

    final ByteData data = await rootBundle.load(asset);
    final Directory directory = await getTemporaryDirectory();
    final File file = File('${directory.path}/unify-timetable-template.xlsx');
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path)],
        subject: l10n.adminImportGetTemplate,
      ),
    );
  }

  Future<void> _editSemester(BuildContext context, WidgetRef ref) =>
      showUSheet<void>(
        context,
        title: L.of(context).adminSemester,
        builder: (BuildContext sheet) => const _SemesterForm(),
      );

  Future<void> _editHolidays(BuildContext context, WidgetRef ref) =>
      showUSheet<void>(
        context,
        title: L.of(context).adminHolidays,
        builder: (BuildContext sheet) => const _HolidayList(),
      );

  Future<void> _showBellSchedule(BuildContext context, WidgetRef ref) =>
      showUSheet<void>(
        context,
        title: L.of(context).adminBellSchedule,
        builder: (BuildContext sheet) => const _BellScheduleEditor(),
      );

  Future<void> _changeAdminCode(BuildContext context, WidgetRef ref) =>
      showUSheet<void>(
        context,
        title: L.of(context).adminChangeAdminCode,
        builder: (BuildContext sheet) => const _AdminCodeForm(),
      );
}

class _SemesterForm extends ConsumerStatefulWidget {
  const _SemesterForm();

  @override
  ConsumerState<_SemesterForm> createState() => _SemesterFormState();
}

class _SemesterFormState extends ConsumerState<_SemesterForm> {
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

class _HolidayList extends ConsumerStatefulWidget {
  const _HolidayList();

  @override
  ConsumerState<_HolidayList> createState() => _HolidayListState();
}

class _HolidayListState extends ConsumerState<_HolidayList> {
  List<Holiday> _holidays = const <Holiday>[];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<Holiday> holidays = await ref
        .read(adminRepositoryProvider)
        .holidays();
    if (mounted) {
      setState(() {
        _holidays = holidays;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final DateFormat format = DateFormat('d MMM', locale);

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
          if (_holidays.isNotEmpty)
            UListSection(
              children: <Widget>[
                for (final Holiday holiday in _holidays)
                  UListRow(
                    label: holiday.name,
                    value:
                        '${format.format(holiday.startDate)}–'
                        '${format.format(holiday.endDate)}',
                    showChevron: false,
                    onTap: () async {
                      await ref
                          .read(adminRepositoryProvider)
                          .deleteHoliday(holiday.id);
                      invalidateAdminData(ref);
                      await _load();
                    },
                  ),
              ],
            ),
          const SizedBox(height: USpace.s20),
          USecondaryButton(
            label: l10n.adminAddHoliday,
            onPressed: () => _addHoliday(context),
          ),
        ],
      ),
    );
  }

  Future<void> _addHoliday(BuildContext context) async {
    final L l10n = L.of(context);
    final TextEditingController name = TextEditingController();
    final DateTime now = ref.read(nowProvider)();

    final DateTime? start = await showUDatePicker(
      context,
      initial: now,
      title: l10n.adminSemesterStart,
    );
    if (start == null || !context.mounted) {
      name.dispose();
      return;
    }
    final DateTime? end = await showUDatePicker(
      context,
      initial: start,
      first: start,
      title: l10n.adminSemesterEnd,
    );
    if (end == null || !context.mounted) {
      name.dispose();
      return;
    }

    await showUSheet<void>(
      context,
      title: l10n.adminHolidayName,
      builder: (BuildContext sheet) => Padding(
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
              controller: name,
              label: l10n.adminHolidayName,
              autofocus: true,
            ),
            const SizedBox(height: USpace.s24),
            UPrimaryButton(
              label: l10n.actionAdd,
              onPressed: () async {
                Navigator.of(sheet).pop();
                await ref
                    .read(adminRepositoryProvider)
                    .upsertHoliday(
                      Holiday(
                        id: '',
                        name: name.text.trim(),
                        startDate: start,
                        endDate: end,
                      ),
                    );
                invalidateAdminData(ref);
                await _load();
              },
            ),
          ],
        ),
      ),
    );
    name.dispose();
  }
}

class _AdminCodeForm extends ConsumerStatefulWidget {
  const _AdminCodeForm();

  @override
  ConsumerState<_AdminCodeForm> createState() => _AdminCodeFormState();
}

class _AdminCodeFormState extends ConsumerState<_AdminCodeForm> {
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
class _BellScheduleEditor extends ConsumerStatefulWidget {
  const _BellScheduleEditor();

  @override
  ConsumerState<_BellScheduleEditor> createState() =>
      _BellScheduleEditorState();
}

class _BellScheduleEditorState extends ConsumerState<_BellScheduleEditor> {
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
