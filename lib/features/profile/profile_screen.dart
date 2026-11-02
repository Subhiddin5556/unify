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
import 'attendance_card.dart';
import 'grades_cards.dart';
import 'notification_settings.dart';
import 'profile_cards.dart';

/// Who the student is, and how the semester is going.
///
/// In the order the portal's own web profile puts them: identity, attendance,
/// GPA, marks. Read-only throughout — everything here is the portal's, and
/// nothing in Unify can change any of it, so there is no edit button anywhere
/// on the screen.
///
/// **Only what the portal actually said.** The two that have nowhere to get
/// their data from are a footnote rather than two cards, and anything the
/// portal leaves out leaves no trace: there is no row that reads "Group: —",
/// and the badge that said "Active" is gone — it told a student something
/// they could already tell from being signed in, and it was the one chip on a
/// screen with no other chips. See `docs/portal-api.md` for what is being
/// asked for.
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
                // quiet line until then.
                //
                // The line used to be a card of its own — an icon, a heading
                // and two paragraphs, all of it to say that the portal does
                // not publish marks. It was the largest thing on Profile that
                // contained no information about the student, and it will stay
                // on the screen until the portal grows an endpoint, which is
                // not soon. Said in a footnote it is still said: a student
                // looking for their marks finds out why they are not here,
                // and nobody else has to scroll past a box about it.
                if (!grades.gpa.isEmpty) ...<Widget>[
                  GpaCard(gpa: grades.gpa, l10n: l10n),
                  const SizedBox(height: USpace.s16),
                ],
                if (grades.courses.isNotEmpty)
                  GradesCard(grades: grades.courses, l10n: l10n)
                else if (grades.gpa.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: USpace.s4,
                    ),
                    child: Text(
                      grades.available
                          ? l10n.gradesNoneYet
                          : l10n.gradesGpaUnavailable,
                      style: UText.footnote.copyWith(
                        color: UColor.textTertiary,
                      ),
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
          // The code they sign in with, in tabular figures so it reads as an
          // identifier rather than as a word.
          //
          // **Kept, and quieted.** It earns its line: it is what the
          // university identifies them by, what every form and every exam
          // hall asks for, and the only thing on the screen that says *which
          // account* is signed in — which matters on a phone that has been
          // handed to a friend. What it had not earned was the accent colour
          // at semibold directly under the name, which made the loudest thing
          // on Profile a number the student already knows. Secondary grey
          // says the same fact without competing with their own name for it.
          Text(
            student.username,
            style: UText.subheadline
                .copyWith(color: UColor.textSecondary)
                .tabular,
          ),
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
