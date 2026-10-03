import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/date_picker.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// The holidays, listed and edited.
///
/// A date inside one of these replaces the whole day — readme §7 — so getting
/// the ranges right matters more than it looks.
Future<void> showHolidaysSheet(BuildContext context) => showUSheet<void>(
  context,
  title: L.of(context).adminHolidays,
  builder: (BuildContext sheet) => const HolidayList(),
);

class HolidayList extends ConsumerStatefulWidget {
  const HolidayList({super.key});

  @override
  ConsumerState<HolidayList> createState() => HolidayListState();
}

class HolidayListState extends ConsumerState<HolidayList> {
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
