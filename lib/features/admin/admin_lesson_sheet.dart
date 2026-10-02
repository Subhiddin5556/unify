import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';

/// Edits one lesson of the weekly timetable.
///
/// A null [lesson] adds a new one. The bell schedule fills the times in, because
/// an admin should almost never have to type a time — but custom times stay
/// available, since timetables always have an exception.
Future<void> showAdminLessonSheet(
  BuildContext context,
  WidgetRef ref, {
  required String courseId,
  required int weekday,
  Lesson? lesson,
  List<BellPeriod> bellPeriods = const <BellPeriod>[],
}) {
  final L l10n = L.of(context);
  return showUSheet<void>(
    context,
    title: lesson == null ? l10n.adminAddLesson : l10n.adminEditLesson,
    builder: (BuildContext sheet) => _LessonForm(
      courseId: courseId,
      weekday: weekday,
      lesson: lesson,
      bellPeriods: bellPeriods,
    ),
  );
}

class _LessonForm extends ConsumerStatefulWidget {
  const _LessonForm({
    required this.courseId,
    required this.weekday,
    required this.lesson,
    required this.bellPeriods,
  });

  final String courseId;
  final int weekday;
  final Lesson? lesson;
  final List<BellPeriod> bellPeriods;

  @override
  ConsumerState<_LessonForm> createState() => _LessonFormState();
}

class _LessonFormState extends ConsumerState<_LessonForm> {
  late final TextEditingController _subject;
  late final TextEditingController _room;
  late final TextEditingController _building;
  late final TextEditingController _teacher;
  late final TextEditingController _notes;

  late LocalTime _start;
  late LocalTime _end;
  late LessonType _type;
  late WeekParity _week;
  late int _subgroup;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final Lesson? l = widget.lesson;
    _subject = TextEditingController(text: l?.subject ?? '');
    _room = TextEditingController(text: l?.room ?? '');
    _building = TextEditingController(text: l?.building ?? '');
    _teacher = TextEditingController(text: l?.teacher ?? '');
    _notes = TextEditingController(text: l?.notes ?? '');

    // A new lesson starts in the first free-looking period, so the common case
    // is three taps rather than a form.
    _start =
        l?.start ??
        widget.bellPeriods.firstOrNull?.start ??
        const LocalTime(8, 0);
    _end =
        l?.end ?? widget.bellPeriods.firstOrNull?.end ?? const LocalTime(9, 20);
    _type = l?.type ?? LessonType.lecture;
    _week = l?.week ?? WeekParity.all;
    _subgroup = l?.subgroup ?? Subgroup.all;
  }

  @override
  void dispose() {
    _subject.dispose();
    _room.dispose();
    _building.dispose();
    _teacher.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _canSave => !_busy && _subject.text.trim().isNotEmpty;

  Future<void> _save() async {
    setState(() => _busy = true);
    await ref
        .read(adminRepositoryProvider)
        .upsertLesson(
          Lesson(
            id: widget.lesson?.id ?? '',
            courseId: widget.courseId,
            weekday: widget.weekday,
            start: _start,
            end: _end,
            subject: _subject.text.trim(),
            type: _type,
            room: _blank(_room),
            building: _blank(_building),
            teacher: _blank(_teacher),
            week: _week,
            subgroup: _subgroup,
            notes: _blank(_notes),
          ),
        );
    invalidateAdminData(ref);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final Lesson? lesson = widget.lesson;
    if (lesson == null) {
      return;
    }
    setState(() => _busy = true);
    await ref.read(adminRepositoryProvider).deleteLesson(lesson.id);
    invalidateAdminData(ref);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  static String? _blank(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UTextField(
              controller: _subject,
              label: l10n.adminFieldSubject,
              autofocus: widget.lesson == null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: USpace.s16),
            UListSection(
              children: <Widget>[
                UListRow(
                  label: l10n.adminFieldStart,
                  value: '${_start.format()}–${_end.format()}',
                  onTap: () => _pickPeriod(context),
                ),
                UListRow(
                  label: l10n.adminFieldType,
                  value: l10n.lessonType(_type),
                  onTap: () => _pickType(context),
                ),
                UListRow(
                  label: l10n.adminFieldWeek,
                  value: switch (_week) {
                    WeekParity.all => l10n.adminWeekAll,
                    WeekParity.odd => l10n.adminWeekOdd,
                    WeekParity.even => l10n.adminWeekEven,
                  },
                  onTap: () => _pickWeek(context),
                ),
                UListRow(
                  label: l10n.adminFieldSubgroup,
                  value: _subgroup == Subgroup.all
                      ? l10n.subgroupWhole
                      : l10n.subgroupNumbered(_subgroup),
                  onTap: () => _pickSubgroup(context),
                ),
              ],
            ),
            const SizedBox(height: USpace.s16),
            UTextField(controller: _room, label: l10n.adminFieldRoom),
            const SizedBox(height: USpace.s12),
            UTextField(controller: _building, label: l10n.adminFieldBuilding),
            const SizedBox(height: USpace.s12),
            UTextField(controller: _teacher, label: l10n.adminFieldTeacher),
            const SizedBox(height: USpace.s12),
            UTextField(
              controller: _notes,
              label: l10n.adminFieldNotes,
              maxLines: 2,
            ),
            const SizedBox(height: USpace.s24),
            UPrimaryButton(
              label: l10n.actionSave,
              busy: _busy,
              onPressed: _canSave ? _save : null,
            ),
            if (widget.lesson != null) ...<Widget>[
              const SizedBox(height: USpace.s8),
              Center(
                child: UTextButton(
                  label: l10n.adminDeleteLesson,
                  destructive: true,
                  onPressed: _busy ? null : _delete,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickPeriod(BuildContext context) => _choose<int>(
    context,
    title: L.of(context).adminFieldStart,
    options: <(int, String)>[
      for (int i = 0; i < widget.bellPeriods.length; i++)
        (
          i,
          '${L.of(context).adminBellPeriod(widget.bellPeriods[i].number)} · '
              '${widget.bellPeriods[i].start.format()}–'
              '${widget.bellPeriods[i].end.format()}',
        ),
    ],
    selected: -1,
    onPicked: (int index) => setState(() {
      _start = widget.bellPeriods[index].start;
      _end = widget.bellPeriods[index].end;
    }),
  );

  Future<void> _pickType(BuildContext context) => _choose<LessonType>(
    context,
    title: L.of(context).adminFieldType,
    options: LessonType.values
        .map((LessonType t) => (t, L.of(context).lessonType(t)))
        .toList(growable: false),
    selected: _type,
    onPicked: (LessonType t) => setState(() => _type = t),
  );

  Future<void> _pickWeek(BuildContext context) {
    final L l10n = L.of(context);
    return _choose<WeekParity>(
      context,
      title: l10n.adminFieldWeek,
      options: <(WeekParity, String)>[
        (WeekParity.all, l10n.adminWeekAll),
        (WeekParity.odd, l10n.adminWeekOdd),
        (WeekParity.even, l10n.adminWeekEven),
      ],
      selected: _week,
      onPicked: (WeekParity w) => setState(() => _week = w),
    );
  }

  Future<void> _pickSubgroup(BuildContext context) {
    final L l10n = L.of(context);
    return _choose<int>(
      context,
      title: l10n.adminFieldSubgroup,
      options: <(int, String)>[
        (Subgroup.all, l10n.subgroupWhole),
        (1, l10n.subgroupNumbered(1)),
        (2, l10n.subgroupNumbered(2)),
      ],
      selected: _subgroup,
      onPicked: (int s) => setState(() => _subgroup = s),
    );
  }

  Future<void> _choose<T>(
    BuildContext context, {
    required String title,
    required List<(T, String)> options,
    required T selected,
    required ValueChanged<T> onPicked,
  }) => showUSheet<void>(
    context,
    title: title,
    builder: (BuildContext sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: UListSection(
        children: <Widget>[
          for (final (T value, String label) option in options)
            UListRow(
              label: option.$2,
              showChevron: false,
              onTap: () {
                Navigator.of(sheet).pop();
                onPicked(option.$1);
              },
              trailing: option.$1 == selected
                  ? const Icon(UIcons.check, size: 20, color: UColor.next)
                  : const SizedBox(width: 20),
            ),
        ],
      ),
    ),
  );
}
