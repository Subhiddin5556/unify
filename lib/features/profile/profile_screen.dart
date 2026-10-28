import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/accent.dart';
import '../../design/components/avatar.dart';
import '../../design/components/chips.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/refresh.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../shared/offline_note.dart';
import '../shared/resync.dart';
import 'attendance_card.dart';
import 'grades_cards.dart';
import 'notification_settings.dart';
import 'profile_cards.dart';

/// Who the student is, and how the semester is going.
///
/// Four cards, in the order the portal's own web profile puts them: identity,
/// attendance, GPA, grades. Read-only throughout — everything here is the
/// portal's, and nothing in Unify can change any of it, so there is no edit
/// button anywhere on the screen.
///
/// Two of the four have nowhere to get their data from yet and say so in as
/// many words. An empty card is indistinguishable from a student with no
/// marks, and those are not the same thing — see `docs/portal-api.md` for what is
/// being asked for.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.onSignedOut});

  final VoidCallback? onSignedOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final StudentContext? data = ref.watch(studentContextProvider).value;
    // The synced copy first: `GET profile/` fills in the real name and
    // speciality a moment after a sign-in that only knew a student code, and
    // this is what puts them on screen then rather than on the next launch.
    // The session is what there is before the first sync finishes.
    final StudentProfile? student =
        data?.student ?? ref.watch(sessionProvider).value?.student;
    final Grades grades = ref.watch(gradesProvider).value ?? const Grades();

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
                  _Identity(student: student, l10n: l10n),
                  const SizedBox(height: USpace.s16),
                ],
                if (data != null) ...<Widget>[
                  AttendanceCard(data: data.data, l10n: l10n),
                  const SizedBox(height: USpace.s16),
                ],
                // Two cards once there is something to put in them, and one
                // honest note until then: both wait on the endpoint the portal
                // does not have, and two empty boxes stacked up is worse than
                // one sentence saying why.
                if (!grades.gpa.isEmpty) ...<Widget>[
                  GpaCard(gpa: grades.gpa, l10n: l10n),
                  const SizedBox(height: USpace.s16),
                ],
                if (grades.courses.isNotEmpty)
                  GradesCard(grades: grades.courses, l10n: l10n)
                else if (grades.gpa.isEmpty)
                  UProfileCard(
                    icon: UIcons.grades,
                    title: '${l10n.gradesCardTitle} · ${l10n.gpaTitle}',
                    child: grades.available
                        ? Text(
                            l10n.gradesNoneYet,
                            style: UText.body.copyWith(
                              color: UColor.textSecondary,
                            ),
                          )
                        : UNotAvailableYet(
                            body: l10n.gradesGpaUnavailable,
                            l10n: l10n,
                          ),
                  ),
                const SizedBox(height: USpace.s32),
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

/// The photo, the name, the student code, and what they are studying.
class _Identity extends ConsumerWidget {
  const _Identity({required this.student, required this.l10n});

  final StudentProfile student;
  final L l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Uint8List? photo = ref.watch(studentPhotoProvider).value;

    return UProfileCard(
      child: Column(
        children: <Widget>[
          UAvatar(
            name: student.displayName,
            photo: photo,
            size: 120,
            ring: true,
          ),
          const SizedBox(height: USpace.s16),
          Text(
            student.displayName,
            style: UText.title1,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: USpace.s4),
          // The code they sign in with, in the accent colour and in tabular
          // figures, so it reads as an identifier rather than as a word. The
          // reference design puts it in pink; amber is this app's accent and
          // the nearest thing it has to one.
          Text(
            student.username,
            style: UText.subheadline
                .copyWith(color: UAccent.color, fontWeight: FontWeight.w600)
                .tabular,
          ),
          // Only when the portal says so. A badge that is always there says
          // nothing at all.
          if (student.isActive ?? false) ...<Widget>[
            const SizedBox(height: USpace.s12),
            UChip(label: l10n.profileActive, tone: UChipTone.neutral),
          ],
          if (student.speciality case final String speciality) ...<Widget>[
            const SizedBox(height: USpace.s16),
            Text(
              l10n.profileSpeciality(speciality),
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
          if (student.year case final String year) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              l10n.profileCourse(year),
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          ] else if (student.group case final String group) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              group,
              style: UText.subheadline.copyWith(color: UColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
