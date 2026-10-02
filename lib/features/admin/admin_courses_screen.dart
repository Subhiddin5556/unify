import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../data/admin_repository.dart';
import '../../design/components/buttons.dart';
import '../../design/components/chips.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/components/sheet.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toast.dart';
import '../../design/components/toggle.dart';
import '../../design/illustrations/illustrations.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/code.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// Courses and their codes.
class AdminCoursesScreen extends ConsumerWidget {
  const AdminCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final List<Course> courses =
        ref.watch(adminCoursesProvider).value ?? const <Course>[];

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminTabCourses,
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
                if (courses.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: USpace.s40),
                    child: Column(
                      children: <Widget>[
                        const UIllustration.semesterAhead(size: 80),
                        const SizedBox(height: USpace.s16),
                        Text(l10n.adminNoCourses, style: UText.title3),
                        const SizedBox(height: USpace.s4),
                        Text(
                          l10n.adminNoCoursesSub,
                          style: UText.subheadline.copyWith(
                            color: UColor.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  for (final Course course in courses) ...<Widget>[
                    _CourseCard(course: course),
                    const SizedBox(height: USpace.s12),
                  ],
                const SizedBox(height: USpace.s12),
                UPrimaryButton(
                  label: l10n.adminNewCourse,
                  onPressed: () => showNewCourseSheet(context, ref),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseCard extends ConsumerWidget {
  const _CourseCard({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);

    return UPressable(
      onTap: () => _showCourseActions(context, ref, course),
      haptic: UPressHaptic.selection,
      scale: 1,
      dim: 0.7,
      child: USurface(
        padding: const EdgeInsets.all(USpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    course.shortName,
                    style: UText.headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (course.archived)
                  UChip(label: l10n.adminArchived, tone: UChipTone.neutral),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              course.title,
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: USpace.s12),
            Row(
              children: <Widget>[
                if (course.joinCode != null)
                  UChip(
                    label: course.joinCode!,
                    color: UColor.next,
                    tabularFigures: true,
                  ),
                const SizedBox(width: USpace.s8),
                if (course.studentCount != null)
                  UChip(
                    label: l10n.adminStudentCount(course.studentCount!),
                    tone: UChipTone.neutral,
                    tabularFigures: true,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Copy, share, regenerate, archive.
Future<void> _showCourseActions(
  BuildContext context,
  WidgetRef ref,
  Course course,
) {
  final L l10n = L.of(context);
  final AdminRepository admin = ref.read(adminRepositoryProvider);

  return showUSheet<void>(
    context,
    title: course.shortName,
    builder: (BuildContext sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: UListSection(
        children: <Widget>[
          if (course.joinCode != null) ...<Widget>[
            UListRow(
              label: l10n.adminCopyCode,
              value: course.joinCode,
              showChevron: false,
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: course.joinCode!));
                if (sheet.mounted) {
                  Navigator.of(sheet).pop();
                  showUToast(context, l10n.adminCodeCopied);
                }
              },
            ),
            UListRow(
              label: l10n.adminShareCode,
              showChevron: false,
              onTap: () {
                Navigator.of(sheet).pop();
                SharePlus.instance.share(
                  ShareParams(
                    text: '${course.title}\n${course.joinCode}',
                    subject: course.shortName,
                  ),
                );
              },
            ),
            UListRow(
              label: l10n.adminRegenerateCode,
              showChevron: false,
              onTap: () async {
                Navigator.of(sheet).pop();
                await admin.regenerateJoinCode(course.id);
                invalidateAdminData(ref);
                if (context.mounted) {
                  showUToast(context, l10n.adminRegenerateWarning);
                }
              },
            ),
          ],
          UListRow(
            label: course.archived
                ? l10n.adminUnarchiveCourse
                : l10n.adminArchiveCourse,
            destructive: !course.archived,
            showChevron: false,
            onTap: () async {
              Navigator.of(sheet).pop();
              await admin.archiveCourse(course.id, archived: !course.archived);
              invalidateAdminData(ref);
            },
          ),
        ],
      ),
    ),
  );
}

/// Creating a course: a short name, a title, whether it splits, and optionally
/// a code the admin chooses instead of a generated one.
Future<void> showNewCourseSheet(BuildContext context, WidgetRef ref) {
  final L l10n = L.of(context);
  return showUSheet<void>(
    context,
    title: l10n.adminNewCourse,
    builder: (BuildContext sheet) => const _NewCourseForm(),
  );
}

class _NewCourseForm extends ConsumerStatefulWidget {
  const _NewCourseForm();

  @override
  ConsumerState<_NewCourseForm> createState() => _NewCourseFormState();
}

class _NewCourseFormState extends ConsumerState<_NewCourseForm> {
  final TextEditingController _shortName = TextEditingController();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _code = TextEditingController();

  bool _hasSubgroups = false;
  bool _customCode = false;
  bool _busy = false;

  @override
  void dispose() {
    _shortName.dispose();
    _title.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _canSave =>
      !_busy &&
      _shortName.text.trim().isNotEmpty &&
      _title.text.trim().isNotEmpty &&
      (!_customCode ||
          UnifyCode.looksLikeCourseCode(UnifyCode.normalize(_code.text)));

  Future<void> _save() async {
    setState(() => _busy = true);
    await ref
        .read(adminRepositoryProvider)
        .createCourse(
          shortName: _shortName.text,
          title: _title.text,
          hasSubgroups: _hasSubgroups,
          joinCode: _customCode ? _code.text : null,
        );
    invalidateAdminData(ref);
    if (mounted) {
      Navigator.of(context).pop();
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
            controller: _shortName,
            label: l10n.adminCourseShortName,
            hint: l10n.adminCourseShortNameHint,
            textCapitalization: TextCapitalization.characters,
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: USpace.s16),
          UTextField(
            controller: _title,
            label: l10n.adminCourseTitle,
            hint: l10n.adminCourseTitleHint,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: USpace.s16),
          UListSection(
            children: <Widget>[
              UListRow(
                label: l10n.adminCourseHasSubgroups,
                trailing: UToggle(
                  value: _hasSubgroups,
                  onChanged: (bool v) => setState(() => _hasSubgroups = v),
                ),
              ),
              UListRow(
                label: l10n.adminCourseCustomCode,
                trailing: UToggle(
                  value: _customCode,
                  onChanged: (bool v) => setState(() => _customCode = v),
                ),
              ),
            ],
          ),
          if (_customCode) ...<Widget>[
            const SizedBox(height: USpace.s16),
            UTextField(
              controller: _code,
              label: l10n.adminCourseCode,
              textCapitalization: TextCapitalization.characters,
              maxLength: UnifyCode.courseLength,
              tabularFigures: true,
              inputFormatters: const <TextInputFormatter>[UCodeTextFormatter()],
              onChanged: (_) => setState(() {}),
            ),
          ],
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

/// Keeps a typed join code to the shape a join code can have.
class UCodeTextFormatter extends TextInputFormatter {
  const UCodeTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String cleaned = UnifyCode.normalize(newValue.text);
    final String clamped = cleaned.length > UnifyCode.courseLength
        ? cleaned.substring(0, UnifyCode.courseLength)
        : cleaned;
    return TextEditingValue(
      text: clamped,
      selection: TextSelection.collapsed(offset: clamped.length),
    );
  }
}
