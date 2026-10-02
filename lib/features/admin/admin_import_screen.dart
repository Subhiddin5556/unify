import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../app/providers.dart';
import '../../data/admin_repository.dart';
import '../../data/import/sheet_readers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/text_field.dart';
import '../../design/components/toast.dart';
import '../../design/components/toggle.dart';
import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/import/import_check.dart';
import '../../domain/import/import_diff.dart';
import '../../domain/import/import_issue.dart';
import '../../domain/import/import_parse.dart';
import '../../domain/import/import_table.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import 'import_messages.dart';

/// Check → preview → publish.
///
/// Readme §8: all three ways in — a file, a Google Sheet, or in-app editing —
/// end in the same safe flow, and nothing is written until the admin has seen
/// exactly what would change.
class AdminImportScreen extends ConsumerStatefulWidget {
  const AdminImportScreen({super.key});

  @override
  ConsumerState<AdminImportScreen> createState() => _AdminImportScreenState();
}

class _AdminImportScreenState extends ConsumerState<AdminImportScreen> {
  final TextEditingController _sheetsUrl = TextEditingController();

  ImportCells? _cells;
  ParsedImport? _parsed;
  List<ImportIssue> _warnings = const <ImportIssue>[];
  ImportPreview? _preview;

  bool _createMissingCourses = false;
  bool _notify = true;
  bool _busy = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    _loadSheetsUrl();
  }

  @override
  void dispose() {
    _sheetsUrl.dispose();
    super.dispose();
  }

  Future<void> _loadSheetsUrl() async {
    final String? saved = await ref
        .read(adminRepositoryProvider)
        .readSetting(AdminSettings.sheetsUrl);
    if (saved != null && mounted) {
      _sheetsUrl.text = saved;
    }
  }

  // --- getting the cells ---------------------------------------------------

  Future<void> _pickFile() async {
    final PlatformFile? file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: <String>['csv', 'xlsx'],
    );
    if (file == null) {
      return;
    }

    final Uint8List bytes = await file.readAsBytes();
    final bool isExcel = (file.extension ?? '').toLowerCase() == 'xlsx';
    if (!mounted) {
      return;
    }
    _check(
      isExcel
          ? SheetReaders.fromExcel(bytes)
          : SheetReaders.fromCsvBytes(bytes),
    );
  }

  Future<void> _syncFromSheets() async {
    final String url = _sheetsUrl.text.trim();
    if (url.isEmpty) {
      return;
    }
    setState(() {
      _busy = true;
      _failure = null;
    });

    await ref
        .read(adminRepositoryProvider)
        .writeSetting(AdminSettings.sheetsUrl, url);

    try {
      final http.Response response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw http.ClientException('${response.statusCode}');
      }
      _check(SheetReaders.fromCsv(response.body));
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _failure = L.of(context).adminImportSheetsNote;
        });
      }
    }
  }

  // --- checking ------------------------------------------------------------

  void _check(ImportCells cells) {
    final List<Course> courses =
        ref.read(adminCoursesProvider).value ?? const <Course>[];
    final TimetableData? existing = ref.read(adminTimetableProvider).value;

    final ParsedImport parsed = parseImport(
      cells: cells,
      courses: courses,
      createMissingCourses: _createMissingCourses,
    );

    setState(() {
      _busy = false;
      _failure = null;
      _cells = cells;
      _parsed = parsed;
      _warnings = parsed.hasErrors
          ? const <ImportIssue>[]
          : checkImport(
              parsed,
              bellPeriods: existing?.bellPeriods ?? const <BellPeriod>[],
            );
      _preview = parsed.hasErrors
          ? null
          : buildPreview(
              parsed: parsed,
              existing: _allExistingLessons(),
              courses: courses,
              existingChanges: _allExistingChanges(),
            );
    });
  }

  /// The editor only ever holds one course's timetable, so the preview compares
  /// against whatever is loaded plus nothing else — which is correct, because a
  /// publish only replaces the courses the file names.
  List<Lesson> _allExistingLessons() =>
      ref.read(adminTimetableProvider).value?.lessons ?? const <Lesson>[];

  List<LessonChange> _allExistingChanges() =>
      ref.read(adminTimetableProvider).value?.changes ?? const <LessonChange>[];

  // --- publishing ----------------------------------------------------------

  Future<void> _publish() async {
    final ParsedImport? parsed = _parsed;
    final ImportPreview? preview = _preview;
    if (parsed == null || preview == null || parsed.hasErrors) {
      return;
    }
    setState(() => _busy = true);
    final L l10n = L.of(context);

    final AdminRepository admin = ref.read(adminRepositoryProvider);

    // "Create these courses" really does create them, before the publish that
    // needs them to exist.
    if (_createMissingCourses) {
      for (final String shortName in parsed.unknownCourses) {
        await admin.createCourse(shortName: shortName, title: shortName);
      }
      // Re-check against the courses that now exist, so the new rows get ids.
      ref.invalidate(adminCoursesProvider);
      final List<Course> refreshed = await admin.courses();
      final ParsedImport again = parseImport(
        cells: _cells!,
        courses: refreshed,
      );
      if (again.hasErrors) {
        setState(() {
          _busy = false;
          _parsed = again;
        });
        return;
      }
      await admin.publishTimetable(
        courseIds: again.courseIds.toList(growable: false),
        lessons: again.plainLessons,
        summary: preview.summary,
        notify: _notify,
      );
    } else {
      await admin.publishTimetable(
        courseIds: parsed.courseIds.toList(growable: false),
        lessons: parsed.plainLessons,
        summary: preview.summary,
        notify: _notify,
      );
    }

    invalidateAdminData(ref);
    if (mounted) {
      Navigator.of(context).pop();
      showUToast(context, l10n.adminPublished, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final ParsedImport? parsed = _parsed;

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminImportTitle,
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
                USecondaryButton(
                  label: l10n.adminImportChooseFile,
                  onPressed: _busy ? null : _pickFile,
                ),
                const SizedBox(height: USpace.s24),
                UTextField(
                  controller: _sheetsUrl,
                  label: l10n.adminImportSheetsLink,
                  hint: l10n.adminImportSheetsLinkHint,
                  keyboardType: TextInputType.url,
                  textCapitalization: TextCapitalization.none,
                ),
                const SizedBox(height: USpace.s12),
                USecondaryButton(
                  label: l10n.adminImportFromSheets,
                  onPressed: _busy ? null : _syncFromSheets,
                ),
                const SizedBox(height: USpace.s8),
                Text(
                  l10n.adminImportSheetsNote,
                  style: UText.footnote.copyWith(color: UColor.textTertiary),
                ),
                if (_failure != null) ...<Widget>[
                  const SizedBox(height: USpace.s12),
                  Text(
                    _failure!,
                    style: UText.footnote.copyWith(color: UColor.danger),
                  ),
                ],
                if (parsed != null) ...<Widget>[
                  const SizedBox(height: USpace.s32),
                  ..._results(context, l10n, parsed),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _results(BuildContext context, L l10n, ParsedImport parsed) {
    final List<ImportIssue> errors = parsed.errors;
    final ImportPreview? preview = _preview;

    return <Widget>[
      if (parsed.unknownCourses.isNotEmpty) ...<Widget>[
        USurface(
          padding: const EdgeInsets.all(USpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.adminImportUnknownCourses(
                  parsed.unknownCourses.join(', '),
                ),
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
              ),
              const SizedBox(height: USpace.s12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.adminImportCreateCourses,
                      style: UText.body,
                    ),
                  ),
                  UToggle(
                    value: _createMissingCourses,
                    onChanged: (bool on) {
                      setState(() => _createMissingCourses = on);
                      if (_cells != null) {
                        _check(_cells!);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: USpace.s20),
      ],

      if (errors.isNotEmpty) ...<Widget>[
        _IssueList(
          title: l10n.adminImportErrors(errors.length),
          issues: errors,
          isError: true,
        ),
        const SizedBox(height: USpace.s20),
      ],

      if (_warnings.isNotEmpty) ...<Widget>[
        _IssueList(
          title: l10n.adminImportWarnings(_warnings.length),
          issues: _warnings,
          isError: false,
        ),
        const SizedBox(height: USpace.s20),
      ],

      if (preview != null) ...<Widget>[
        if (!preview.hasChanges)
          USurface(
            padding: const EdgeInsets.all(USpace.s16),
            child: Text(
              l10n.adminImportNoChanges,
              style: UText.body.copyWith(color: UColor.textSecondary),
            ),
          )
        else
          for (final CourseDiff diff in preview.courses) ...<Widget>[
            _CourseDiffCard(diff: diff),
            const SizedBox(height: USpace.s12),
          ],
        const SizedBox(height: USpace.s12),
        UListSection(
          children: <Widget>[
            UListRow(
              label: l10n.adminNotifyStudents,
              trailing: UToggle(
                value: _notify,
                onChanged: (bool on) => setState(() => _notify = on),
              ),
            ),
          ],
        ),
        const SizedBox(height: USpace.s20),
        UPrimaryButton(
          label: l10n.adminPublish,
          busy: _busy,
          onPressed: preview.hasChanges && !parsed.hasErrors ? _publish : null,
        ),
      ],
    ];
  }
}

class _IssueList extends StatelessWidget {
  const _IssueList({
    required this.title,
    required this.issues,
    required this.isError,
  });

  final String title;
  final List<ImportIssue> issues;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return USurface(
      padding: const EdgeInsets.all(USpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isError ? UIcons.warning : UIcons.info,
                size: 16,
                color: isError ? UColor.danger : UColor.next,
              ),
              const SizedBox(width: USpace.s8),
              Text(
                title,
                style: UText.headline.copyWith(
                  color: isError ? UColor.danger : UColor.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: USpace.s12),
          // Long files produce long lists; showing the first dozen is enough to
          // get started, and the count above says how many there are in total.
          for (final ImportIssue issue in issues.take(12))
            Padding(
              padding: const EdgeInsets.only(bottom: USpace.s8),
              child: Text(
                importMessage(l10n, issue),
                style: UText.subheadline.copyWith(color: UColor.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _CourseDiffCard extends StatelessWidget {
  const _CourseDiffCard({required this.diff});

  final CourseDiff diff;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return USurface(
      padding: const EdgeInsets.all(USpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(diff.shortName, style: UText.headline),
          const SizedBox(height: USpace.s8),
          Text(
            <String>[
              if (diff.added.isNotEmpty)
                l10n.adminPreviewAdded(diff.added.length),
              if (diff.changed.isNotEmpty)
                l10n.adminPreviewChanged(diff.changed.length),
              if (diff.removed.isNotEmpty)
                l10n.adminPreviewRemoved(diff.removed.length),
              if (diff.unchanged > 0)
                l10n.adminPreviewUnchanged(diff.unchanged),
            ].join(' · '),
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
          ),
          if (diff.orphanedChanges.isNotEmpty) ...<Widget>[
            const SizedBox(height: USpace.s8),
            Text(
              l10n.adminPreviewOrphans(diff.orphanedChanges.length),
              style: UText.footnote.copyWith(color: UColor.danger),
            ),
          ],
          for (final ChangedLesson change in diff.changed.take(6)) ...<Widget>[
            const SizedBox(height: USpace.s8),
            Text(
              '${change.after.subject} · '
              '${change.differences.map((({String field, String? before, String? after}) d) => '${d.before ?? '—'} → ${d.after ?? '—'}').join(', ')}',
              style: UText.footnote.copyWith(color: UColor.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
