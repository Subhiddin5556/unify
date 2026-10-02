import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/chips.dart';
import '../../design/components/day_strip.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/lesson_row.dart';
import '../../design/components/sheet.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import 'admin_change_sheet.dart';
import 'admin_duplicate_sheet.dart';
import 'admin_lesson_sheet.dart';

/// The timetable, exactly as a student sees it, but editable.
///
/// Readme §6.3. Tapping a lesson asks the question that matters — is this one
/// date, or every week? — because getting that wrong is the difference between
/// "Physics moved on Tuesday" and "Physics has moved forever".
class AdminTimetableScreen extends ConsumerStatefulWidget {
  const AdminTimetableScreen({super.key});

  @override
  ConsumerState<AdminTimetableScreen> createState() =>
      _AdminTimetableScreenState();
}

class _AdminTimetableScreenState extends ConsumerState<AdminTimetableScreen> {
  DateTime? _selected;

  DateTime get _today => Dates.only(ref.read(nowProvider)());

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final List<Course> courses =
        ref.watch(adminCoursesProvider).value ?? const <Course>[];
    final String? courseId = ref.watch(adminSelectedCourseProvider);
    final TimetableData? data = ref.watch(adminTimetableProvider).value;
    final DateTime selected = _selected ??= _today;
    final String locale = Localizations.localeOf(context).toLanguageTag();

    // Most departments have one course, and making them pick it every time is
    // a step that teaches nothing. The first one is selected on arrival; the
    // picker is still there for the rest.
    if (courseId == null && courses.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(adminSelectedCourseProvider) == null) {
          ref
              .read(adminSelectedCourseProvider.notifier)
              .select(courses.first.id);
        }
      });
    }

    Course? course;
    for (final Course c in courses) {
      if (c.id == courseId) {
        course = c;
      }
    }

    final ResolvedDay? day = (course == null || data == null)
        ? null
        : resolveDay(
            course: course,
            // The admin edits every subgroup's lessons, not just the shared ones.
      subgroup: Subgroup.every,
            date: selected,
            data: data,
          );

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminTabTimetable,
        eyebrow: UEyebrow(
          course?.shortName ?? l10n.adminPickCourse,
          color: UColor.next,
        ),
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
                      label: l10n.adminTabCourses,
                      value: course?.title ?? l10n.adminPickCourse,
                      onTap: () => _pickCourse(context, courses),
                    ),
                  ],
                ),
                if (course != null)
                  ..._editorBody(
                    context: context,
                    l10n: l10n,
                    locale: locale,
                    course: course,
                    day: day,
                    selected: selected,
                    data: data,
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  /// The editor itself, with a course that is known to exist.
  ///
  /// Split out so the callbacks below take a plain [Course] rather than trying
  /// to promote a nullable local, which a closure cannot do.
  List<Widget> _editorBody({
    required BuildContext context,
    required L l10n,
    required String locale,
    required Course course,
    required ResolvedDay? day,
    required DateTime selected,
    required TimetableData? data,
  }) => <Widget>[
    const SizedBox(height: USpace.s20),
    UDayStrip(
      days: _weekEntries(selected, data),
      selected: selected,
      today: _today,
      onSelect: (DateTime d) => setState(() => _selected = d),
    ),
    const SizedBox(height: USpace.s16),
    Text(
      DateFormat('EEEE d MMMM', locale).format(selected),
      style: UText.footnote.copyWith(color: UColor.textSecondary),
    ),
    const SizedBox(height: USpace.s8),
    if (day == null || day.lessons.isEmpty)
      USurface(
        padding: const EdgeInsets.all(USpace.s16),
        child: Text(
          l10n.dayNoLessons,
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
        ),
      )
    else
      USurface(
        padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final ResolvedLesson lesson in day.lessons)
              ULessonRow(
                lesson: lesson,
                showSubgroup: true,
                onTap: () =>
                    _editLesson(context, course, lesson, selected, data),
                // Long-press goes straight to the weekly lesson, because
                // copying or deleting is never a one-day thing.
                onLongPress: lesson.source == null
                    ? null
                    : () => showDuplicateSheet(
                        context,
                        ref,
                        lesson: lesson.source!,
                      ),
              ),
          ],
        ),
      ),
    const SizedBox(height: USpace.s20),
    UPrimaryButton(
      label: l10n.adminAddLesson,
      onPressed: () => showAdminLessonSheet(
        context,
        ref,
        courseId: course.id,
        weekday: selected.weekday,
        bellPeriods: data?.bellPeriods ?? const <BellPeriod>[],
      ),
    ),
  ];

  List<UDayStripEntry> _weekEntries(DateTime inWeek, TimetableData? data) {
    final DateTime monday = Dates.startOfWeek(inWeek);
    return List<UDayStripEntry>.generate(6, (int i) {
      final DateTime date = Dates.addDays(monday, i);
      final bool hasChanges =
          data != null &&
          data.changes.any((LessonChange c) => Dates.sameDay(c.date, date));
      return UDayStripEntry(date: date, hasChanges: hasChanges);
    });
  }

  Future<void> _pickCourse(BuildContext context, List<Course> courses) =>
      showUSheet<void>(
        context,
        title: L.of(context).adminPickCourse,
        builder: (BuildContext sheet) => Padding(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            0,
            USpace.screenX,
            USpace.s16,
          ),
          child: UListSection(
            children: <Widget>[
              for (final Course course in courses)
                UListRow(
                  label: course.shortName,
                  value: course.title,
                  showChevron: false,
                  onTap: () {
                    Navigator.of(sheet).pop();
                    ref
                        .read(adminSelectedCourseProvider.notifier)
                        .select(course.id);
                  },
                ),
            ],
          ),
        ),
      );

  /// The question readme §6.3 insists on, asked before anything is edited.
  Future<void> _editLesson(
    BuildContext context,
    Course course,
    ResolvedLesson lesson,
    DateTime date,
    TimetableData? data,
  ) async {
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final Lesson? source = lesson.source;

    // An extra lesson exists only on this date, so there is nothing to ask.
    if (source == null) {
      return showOneDayChangeSheet(
        context,
        ref,
        courseId: course.id,
        date: date,
      );
    }

    await showUSheet<void>(
      context,
      title: l10n.adminScopeQuestion,
      builder: (BuildContext sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(
          USpace.screenX,
          0,
          USpace.screenX,
          USpace.s16,
        ),
        child: UListSection(
          children: <Widget>[
            UListRow(
              label: l10n.adminScopeOnlyDate(
                DateFormat('EEE, d MMM', locale).format(date),
              ),
              showChevron: false,
              onTap: () {
                Navigator.of(sheet).pop();
                showOneDayChangeSheet(
                  context,
                  ref,
                  courseId: course.id,
                  date: date,
                  lessonId: source.id,
                );
              },
            ),
            UListRow(
              label: l10n.adminScopeEveryWeek,
              showChevron: false,
              onTap: () {
                Navigator.of(sheet).pop();
                showAdminLessonSheet(
                  context,
                  ref,
                  courseId: course.id,
                  weekday: source.weekday,
                  lesson: source,
                  bellPeriods: data?.bellPeriods ?? const <BellPeriod>[],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
