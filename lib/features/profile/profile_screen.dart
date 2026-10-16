import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/avatar.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/refresh.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../shared/offline_note.dart';
import '../shared/resync.dart';
import 'attendance_card.dart';
import 'notification_settings.dart';

/// Who the student is, what they are taking, and how they are doing.
///
/// Read-only throughout: everything here is the portal's, and nothing in Unify
/// can change any of it. The photo, the name and the group come from the sign-in
/// reply; the courses and the attendance from `/schedule/`.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.onSignedOut});

  final VoidCallback? onSignedOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final StudentProfile? student = ref.watch(sessionProvider).value?.student;
    final StudentContext? data = ref.watch(studentContextProvider).value;
    final List<CourseAttendance> subjects =
        data?.data.subjects ?? const <CourseAttendance>[];

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.profileTitle,
        slivers: <Widget>[
          URefreshControl(onRefresh: () => resync(ref)),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s8,
              USpace.screenX,
              USpace.s40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                if (data != null && data.isOffline)
                  OfflineNote(
                    syncedAt: data.syncedAt,
                    now: ref.watch(nowProvider)(),
                  ),
                if (student != null) ...<Widget>[
                  _Header(student: student),
                  const SizedBox(height: USpace.s32),
                ],
                _Courses(subjects: subjects, data: data, l10n: l10n),
                const SizedBox(height: USpace.s32),
                if (subjects.isNotEmpty) ...<Widget>[
                  AttendanceSection(subjects: subjects, l10n: l10n),
                  const SizedBox(height: USpace.s32),
                ],
                const NotificationSettings(),
                const SizedBox(height: USpace.s32),
                // The way out must not depend on the thing that is stuck: a
                // student whose semester never arrives still needs to be able
                // to sign in as someone else.
                SignOutSection(onSignedOut: onSignedOut),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// The photo, the name, the group. Display only — there is no edit button
/// because there is nothing here Unify is allowed to change.
class _Header extends ConsumerWidget {
  const _Header({required this.student});

  final StudentProfile student;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Uint8List? photo = ref.watch(studentPhotoProvider).value;

    return Column(
      children: <Widget>[
        UAvatar(name: student.displayName, photo: photo, size: 96),
        const SizedBox(height: USpace.s16),
        Text(
          student.displayName,
          style: UText.title2,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (student.affiliation case final String affiliation) ...<Widget>[
          const SizedBox(height: USpace.s4),
          Text(
            affiliation,
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

/// Every subject the portal has this student enrolled on, with whoever teaches
/// it — which the attendance summary does not say, so it is read off the
/// lessons themselves.
class _Courses extends StatelessWidget {
  const _Courses({
    required this.subjects,
    required this.data,
    required this.l10n,
  });

  final List<CourseAttendance> subjects;
  final StudentContext? data;
  final L l10n;

  @override
  Widget build(BuildContext context) => UListSection(
    header: l10n.profileCourses,
    children: <Widget>[
      if (subjects.isEmpty)
        UListRow(label: l10n.profileNoCourses, showChevron: false)
      else
        for (final CourseAttendance subject in subjects)
          UListRow(
            label: subject.label,
            value: _teacherOf(subject),
            showChevron: false,
          ),
    ],
  );

  /// The teacher who takes most of a subject's lessons. A subject split between
  /// two is common enough that "most" is the honest answer rather than "the
  /// first one we saw".
  String? _teacherOf(CourseAttendance subject) {
    final Map<String, int> counts = <String, int>{};
    for (final DatedLesson lesson in data?.data.dated ?? const <DatedLesson>[]) {
      final String? teacher = lesson.teacher;
      if (teacher == null || subjectLabelOf(lesson) != subject.label) {
        continue;
      }
      counts[teacher] = (counts[teacher] ?? 0) + 1;
    }
    if (counts.isEmpty) {
      return null;
    }
    return counts.entries
        .reduce(
          (MapEntry<String, int> a, MapEntry<String, int> b) =>
              b.value > a.value ? b : a,
        )
        .key;
  }
}
