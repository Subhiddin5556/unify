import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/avatar.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/refresh.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../shared/offline_note.dart';
import '../shared/resync.dart';
import 'attendance_summary_card.dart';
import 'notification_settings.dart';

/// Who the student is, and the one number that says how the semester is going.
///
/// Read-only throughout: everything here is the portal's, and nothing in Unify
/// can change any of it. The photo, the name, the major and the year come from
/// the sign-in reply; the attendance from `/schedule/`.
///
/// It held two lists before — every subject, and a card of percentages per
/// subject. Both are gone. Eight cards of numbers is a wall nobody reads, and
/// the question a student has is singular: am I all right.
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
                  _Header(student: student, l10n: l10n),
                  const SizedBox(height: USpace.s32),
                ],
                if (subjects.isNotEmpty) ...<Widget>[
                  AttendanceSummaryCard(subjects: subjects, l10n: l10n),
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

/// The hero: photo, name, major, year. Display only — there is no edit button
/// because there is nothing here Unify is allowed to change.
class _Header extends ConsumerWidget {
  const _Header({required this.student, required this.l10n});

  final StudentProfile student;
  final L l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Uint8List? photo = ref.watch(studentPhotoProvider).value;

    return Column(
      children: <Widget>[
        UAvatar(
          name: student.displayName,
          photo: photo,
          size: 128,
          ring: true,
        ),
        const SizedBox(height: USpace.s20),
        Text(
          student.displayName,
          style: UText.title1,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        // Each line only when the portal actually sent it. A "Major: —" row
        // would be the app admitting it does not know, in the place a student
        // looks to see themselves.
        if (student.programme case final String major) ...<Widget>[
          const SizedBox(height: USpace.s8),
          Text(
            major,
            style: UText.subheadline.copyWith(color: UColor.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
        if (student.year case final String year) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            l10n.profileYear(year),
            style: UText.subheadline.copyWith(color: UColor.textTertiary),
            textAlign: TextAlign.center,
          ),
        ] else if (student.group case final String group) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            group,
            style: UText.subheadline.copyWith(color: UColor.textTertiary),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
