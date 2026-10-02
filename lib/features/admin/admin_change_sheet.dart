import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../data/admin_repository.dart';
import '../../design/components/buttons.dart';
import '../../design/components/date_picker.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toast.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';

/// The fast path for urgent news: course → date → lesson → what changed → note.
///
/// Readme §6.3. It publishes immediately, because the whole point of this screen
/// is that a class moved in the next hour.
Future<void> showOneDayChangeSheet(
  BuildContext context,
  WidgetRef ref, {
  String? courseId,
  DateTime? date,
  String? lessonId,
}) {
  final L l10n = L.of(context);
  return showUSheet<void>(
    context,
    title: l10n.adminChangeTitle,
    builder: (BuildContext sheet) => _ChangeForm(
      initialCourseId: courseId,
      initialDate: date,
      initialLessonId: lessonId,
    ),
  );
}

class _ChangeForm extends ConsumerStatefulWidget {
  const _ChangeForm({
    this.initialCourseId,
    this.initialDate,
    this.initialLessonId,
  });

  final String? initialCourseId;
  final DateTime? initialDate;
  final String? initialLessonId;

  @override
  ConsumerState<_ChangeForm> createState() => _ChangeFormState();
}

class _ChangeFormState extends ConsumerState<_ChangeForm> {
  final TextEditingController _note = TextEditingController();
  final TextEditingController _value = TextEditingController();

  String? _courseId;
  late DateTime _date;
  String? _lessonId;
  ChangeKind? _kind;

  /// Which field a "modified" change is editing.
  _ModifiedField _field = _ModifiedField.room;

  TimetableData? _data;
  bool _loading = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _courseId = widget.initialCourseId;
    _date = Dates.only(widget.initialDate ?? ref.read(nowProvider)());
    _lessonId = widget.initialLessonId;
    if (_courseId != null) {
      _load();
    }
  }

  @override
  void dispose() {
    _note.dispose();
    _value.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final String? courseId = _courseId;
    if (courseId == null) {
      return;
    }
    setState(() => _loading = true);
    final TimetableData data = await ref
        .read(adminRepositoryProvider)
        .timetableFor(courseId);
    if (mounted) {
      setState(() {
        _data = data;
        _loading = false;
      });
    }
  }

  List<Course> get _courses =>
      ref.watch(adminCoursesProvider).value ?? const <Course>[];

  Course? get _course {
    for (final Course c in _courses) {
      if (c.id == _courseId) {
        return c;
      }
    }
    return null;
  }

  /// The lessons on the chosen date, resolved exactly as a student sees them.
  List<ResolvedLesson> get _lessonsThatDay {
    final Course? course = _course;
    final TimetableData? data = _data;
    if (course == null || data == null) {
      return const <ResolvedLesson>[];
    }
    return resolveDay(
      course: course,
      // The admin edits every subgroup's lessons, not just the shared ones.
      subgroup: Subgroup.every,
      date: _date,
      data: data,
    ).lessons;
  }

  ResolvedLesson? get _lesson {
    for (final ResolvedLesson l in _lessonsThatDay) {
      if (l.source?.id == _lessonId) {
        return l;
      }
    }
    return null;
  }

  bool get _canPublish {
    if (_busy || _courseId == null || _kind == null) {
      return false;
    }
    if (_kind == ChangeKind.extra) {
      return _value.text.trim().isNotEmpty;
    }
    if (_lessonId == null) {
      return false;
    }
    if (_kind == ChangeKind.cancelled) {
      return true;
    }
    return _value.text.trim().isNotEmpty;
  }

  Future<void> _publish() async {
    setState(() => _busy = true);
    final L l10n = L.of(context);
    final AdminRepository admin = ref.read(adminRepositoryProvider);
    final String text = _value.text.trim();
    final String? note = _note.text.trim().isEmpty ? null : _note.text.trim();

    final LessonChange change = LessonChange(
      id: '',
      courseId: _courseId!,
      date: _date,
      kind: _kind!,
      lessonId: _kind == ChangeKind.extra ? null : _lessonId,
      newSubject: _kind == ChangeKind.extra ? text : null,
      newStart: _kind == ChangeKind.extra
          ? const LocalTime(9, 30)
          : (_kind == ChangeKind.modified && _field == _ModifiedField.time
                ? LocalTime.tryParse(text)
                : null),
      newEnd: _kind == ChangeKind.extra ? const LocalTime(10, 50) : null,
      newRoom: _kind == ChangeKind.modified && _field == _ModifiedField.room
          ? text
          : null,
      newTeacher:
          _kind == ChangeKind.modified && _field == _ModifiedField.teacher
          ? text
          : null,
      note: note,
      createdAt: ref.read(nowProvider)(),
    );

    await admin.upsertChange(change);
    invalidateAdminData(ref);

    if (mounted) {
      Navigator.of(context).pop();
      showUToast(context, l10n.adminChangePublished, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final List<ResolvedLesson> lessons = _lessonsThatDay;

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
                UListRow(
                  label: l10n.adminTabCourses,
                  value: _course?.shortName,
                  onTap: () => _pickCourse(context),
                ),
                UListRow(
                  label: l10n.adminPickDate,
                  value: DateFormat('EEE d MMM', locale).format(_date),
                  onTap: () => _pickDate(context),
                ),
                if (_kind != ChangeKind.extra)
                  UListRow(
                    label: l10n.adminPickLesson,
                    value: _lesson == null
                        ? null
                        : '${_lesson!.start.format()} · ${_lesson!.subject}',
                    onTap: _courseId == null || _loading
                        ? null
                        : () => _pickLesson(context, lessons),
                  ),
              ],
            ),
            if (_courseId != null && !_loading && lessons.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: USpace.s8),
                child: Text(
                  l10n.adminNoLessonsThatDay,
                  style: const TextStyle(
                    inherit: false,
                    color: UColor.textSecondary,
                    fontFamily: UFont.text,
                    fontSize: 13,
                  ),
                ),
              ),
            const SizedBox(height: USpace.s16),
            UListSection(
              header: l10n.adminScopeQuestion,
              children: <Widget>[
                for (final (
                      ChangeKind kind,
                      _ModifiedField? field,
                      String label,
                    )
                    in <(ChangeKind, _ModifiedField?, String)>[
                      (ChangeKind.cancelled, null, l10n.adminChangeCancel),
                      (
                        ChangeKind.modified,
                        _ModifiedField.room,
                        l10n.adminChangeRoom,
                      ),
                      (
                        ChangeKind.modified,
                        _ModifiedField.time,
                        l10n.adminChangeTime,
                      ),
                      (
                        ChangeKind.modified,
                        _ModifiedField.teacher,
                        l10n.adminChangeTeacher,
                      ),
                      (ChangeKind.extra, null, l10n.adminChangeExtra),
                    ])
                  UListRow(
                    label: label,
                    showChevron: false,
                    onTap: () => setState(() {
                      _kind = kind;
                      if (field != null) {
                        _field = field;
                      }
                      _value.clear();
                    }),
                    trailing:
                        _kind == kind && (field == null || _field == field)
                        ? const Icon(UIcons.check, size: 20, color: UColor.next)
                        : const SizedBox(width: 20),
                  ),
              ],
            ),
            if (_kind == ChangeKind.modified ||
                _kind == ChangeKind.extra) ...<Widget>[
              const SizedBox(height: USpace.s16),
              UTextField(
                controller: _value,
                label: switch (_kind) {
                  ChangeKind.extra => l10n.adminFieldSubject,
                  _ => switch (_field) {
                    _ModifiedField.room => l10n.adminFieldRoom,
                    _ModifiedField.time => l10n.adminFieldStart,
                    _ModifiedField.teacher => l10n.adminFieldTeacher,
                  },
                },
                tabularFigures: _field == _ModifiedField.time,
                onChanged: (_) => setState(() {}),
              ),
            ],
            const SizedBox(height: USpace.s16),
            UTextField(
              controller: _note,
              label: l10n.adminChangeNote,
              hint: l10n.adminChangeNoteHint,
              maxLines: 2,
            ),
            const SizedBox(height: USpace.s24),
            UPrimaryButton(
              label: l10n.adminPublishAndNotify,
              busy: _busy,
              onPressed: _canPublish ? _publish : null,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCourse(BuildContext context) => showUSheet<void>(
    context,
    title: L.of(context).adminTabCourses,
    builder: (BuildContext sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: UListSection(
        children: <Widget>[
          for (final Course course in _courses)
            UListRow(
              label: course.shortName,
              value: course.title,
              showChevron: false,
              onTap: () {
                Navigator.of(sheet).pop();
                setState(() {
                  _courseId = course.id;
                  _lessonId = null;
                });
                _load();
              },
            ),
        ],
      ),
    ),
  );

  Future<void> _pickDate(BuildContext context) async {
    final DateTime now = ref.read(nowProvider)();
    final DateTime? picked = await showUDatePicker(
      context,
      initial: _date,
      first: Dates.addDays(now, -30),
      last: Dates.addDays(now, 365),
      title: L.of(context).adminPickDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked;
        _lessonId = null;
      });
    }
  }

  Future<void> _pickLesson(
    BuildContext context,
    List<ResolvedLesson> lessons,
  ) => showUSheet<void>(
    context,
    title: L.of(context).adminPickLesson,
    builder: (BuildContext sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: UListSection(
        children: <Widget>[
          for (final ResolvedLesson lesson in lessons)
            if (lesson.source != null)
              UListRow(
                label: lesson.subject,
                value:
                    '${lesson.start.format()} · '
                    '${L.of(context).lessonType(lesson.type)}',
                showChevron: false,
                onTap: () {
                  Navigator.of(sheet).pop();
                  setState(() => _lessonId = lesson.source!.id);
                },
              ),
        ],
      ),
    ),
  );
}

/// Which single field a "change the …" action edits.
enum _ModifiedField { room, time, teacher }
