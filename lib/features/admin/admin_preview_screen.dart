import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/accent.dart';
import '../../design/components/chips.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/haptics.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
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
        // A stream now, to match: the preview has exactly one answer, so it
        // yields once and ends.
        studentContextProvider.overrideWith((Ref ref) async* {
          final TimetableData data = await ref
              .watch(adminRepositoryProvider)
              .timetableFor(course.id);
          yield StudentContext(
            course: course,
            subgroup: Subgroup.all,
            data: data,
          );
        }),
      ],
      // Back to amber: this is the student's app, and the point of looking at it
      // is to see exactly what they see.
      child: UAccentScope(
        accent: UAccent.student,
        child: _PreviewChrome(
          course: course,
          child: const StudentShell(isPreview: true),
        ),
      ),
    );
  }
}

/// The student app, with the one thing a student never has: a way out.
///
/// The preview used to be the bare shell, which left the system back gesture as
/// the only exit and nothing on screen to say you were in a preview at all. The
/// pill is deliberately small and in the admin's blue, so it reads as a tool
/// sitting on top of the student's app rather than part of it.
class _PreviewChrome extends StatelessWidget {
  const _PreviewChrome({required this.course, required this.child});

  final Course course;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    return Stack(
      children: <Widget>[
        child,
        Positioned(
          top: MediaQuery.paddingOf(context).top + USpace.s8,
          right: USpace.screenX,
          child: _ExitPill(
            label: '${l10n.adminPreviewEyebrow} · ${course.shortName}',
            action: l10n.adminPreviewExit,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

class _ExitPill extends StatelessWidget {
  const _ExitPill({
    required this.label,
    required this.action,
    required this.onTap,
  });

  final String label;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action,
      child: GestureDetector(
        onTap: () {
          UHaptics.selection();
          onTap();
        },
        child: ClipRSuperellipse(
          borderRadius: const BorderRadius.all(Radius.circular(URadius.chip)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: USpace.s12,
                vertical: USpace.s8,
              ),
              color: UColor.surface.withValues(alpha: 0.72),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  UEyebrow(label, color: UColor.next),
                  const SizedBox(width: USpace.s8),
                  Text(
                    action,
                    style: UText.footnote.copyWith(
                      color: UColor.next,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: USpace.s4),
                  const Icon(UIcons.close, size: 14, color: UColor.next),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
