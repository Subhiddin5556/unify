import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/components/toast.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Long-press a lesson to copy it onto other days, or delete it.
///
/// Readme §6.3. Most of a timetable is the same lesson on several days, so this
/// turns the common case into two taps instead of five forms.
Future<void> showDuplicateSheet(
  BuildContext context,
  WidgetRef ref, {
  required Lesson lesson,
}) {
  final L l10n = L.of(context);
  return showUSheet<void>(
    context,
    title: l10n.adminDuplicateLesson,
    builder: (BuildContext sheet) => _DuplicateForm(lesson: lesson),
  );
}

class _DuplicateForm extends ConsumerStatefulWidget {
  const _DuplicateForm({required this.lesson});

  final Lesson lesson;

  @override
  ConsumerState<_DuplicateForm> createState() => _DuplicateFormState();
}

class _DuplicateFormState extends ConsumerState<_DuplicateForm> {
  final Set<int> _days = <int>{};
  bool _busy = false;

  Future<void> _duplicate() async {
    if (_days.isEmpty) {
      return;
    }
    setState(() => _busy = true);
    final L l10n = L.of(context);

    for (final int weekday in _days) {
      // An empty id means "new", which is what upsertLesson keys off.
      await ref
          .read(adminRepositoryProvider)
          .upsertLesson(widget.lesson.copyWith(id: '', weekday: weekday));
    }
    invalidateAdminData(ref);

    if (mounted) {
      Navigator.of(context).pop();
      showUToast(context, l10n.adminDuplicated(_days.length), success: true);
    }
  }

  Future<void> _delete() async {
    setState(() => _busy = true);
    await ref.read(adminRepositoryProvider).deleteLesson(widget.lesson.id);
    invalidateAdminData(ref);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final DateFormat dayName = DateFormat.EEEE(locale);
    // Any Monday, purely to get the weekday names in the right language.
    final DateTime monday = Dates.startOfWeek(DateTime(2026, 10, 5));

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
          UListSection(
            header: l10n.adminDuplicateTo,
            children: <Widget>[
              for (int weekday = 1; weekday <= 7; weekday++)
                if (weekday != widget.lesson.weekday)
                  UListRow(
                    label: dayName.format(Dates.addDays(monday, weekday - 1)),
                    showChevron: false,
                    onTap: () => setState(() {
                      if (!_days.remove(weekday)) {
                        _days.add(weekday);
                      }
                    }),
                    trailing: _days.contains(weekday)
                        ? const Icon(
                            UIcons.check,
                            size: 20,
                            color: UColor.next,
                          )
                        : const SizedBox(width: 20),
                  ),
            ],
          ),
          const SizedBox(height: USpace.s24),
          UPrimaryButton(
            label: l10n.adminDuplicateLesson,
            busy: _busy,
            onPressed: _days.isEmpty || _busy ? null : _duplicate,
          ),
          const SizedBox(height: USpace.s8),
          Center(
            child: UTextButton(
              label: l10n.adminDeleteLesson,
              destructive: true,
              onPressed: _busy ? null : _delete,
            ),
          ),
        ],
      ),
    );
  }
}
