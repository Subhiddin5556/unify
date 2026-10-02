import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/accent.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import '../shell/student_shell.dart';

/// Opens any course's Today and Week exactly as a student sees them.
///
/// Readme §6.3. It is the real student shell, not a mock-up: the course is
/// pushed in by overriding the one provider the student screens read from, so
/// what the admin sees here is what the student sees, down to the "now" line.
class AdminPreviewScreen extends ConsumerWidget {
  const AdminPreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final List<Course> courses =
        ref.watch(adminCoursesProvider).value ?? const <Course>[];

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.adminPreviewAsStudent,
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s8,
              USpace.screenX,
              USpace.s40,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                UListSection(
                  header: l10n.adminPickCourse,
                  children: <Widget>[
                    for (final Course course in courses)
                      UListRow(
                        label: course.shortName,
                        value: course.title,
                        onTap: () => Navigator.of(context).push<void>(
                          PageRouteBuilder<void>(
                            pageBuilder: (_, _, _) =>
                                _PreviewOf(course: course),
                          ),
                        ),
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
}

/// The student shell, with one course forced in.
class _PreviewOf extends ConsumerWidget {
  const _PreviewOf({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProviderScope(
      // ignore: always_specify_types — Override is not exported by flutter_riverpod.
      overrides: [
        studentContextProvider.overrideWith((Ref ref) async {
          final TimetableData data = await ref
              .watch(adminRepositoryProvider)
              .timetableFor(course.id);
          return StudentContext(
            course: course,
            subgroup: Subgroup.all,
            data: data,
          );
        }),
      ],
      // Back to amber: this is the student's app, and the point of looking at it
      // is to see exactly what they see.
      child: const UAccentScope(
        accent: UAccent.student,
        child: StudentShell(),
      ),
    );
  }
}
