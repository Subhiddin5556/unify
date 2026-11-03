import 'dart:typed_data';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/refresh.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../shared/offline_note.dart';
import '../shared/resync.dart';
import 'attendance_card.dart';
import 'grades_cards.dart';
import 'notification_settings.dart';
import 'profile_header.dart';

/// Who the student is, and how the semester is going.
///
/// In the order the portal's own web profile puts them: identity, attendance,
/// GPA, marks. Read-only throughout — everything here is the portal's, and
/// nothing in Unify can change any of it, so there is no edit button anywhere
/// on the screen.
///
/// **The photo leads.** A circle with the name under it, which shrinks into
/// the top bar as the screen scrolls and stays there — see
/// [ProfilePhotoHeader]. The facts that used to be stacked under it inside a
/// card are a grouped list now, one fact to a row with its caption beneath it,
/// which leaves the student's own name as the largest thing on their own
/// screen.
///
/// **Only what the portal actually said.** The two cards that have nowhere to
/// get their data from are a footnote rather than two cards, and anything the
/// portal leaves out leaves no trace: there is no row that reads "Group: —",
/// and the badge that said "Active" is gone — it told a student something they
/// could already tell from being signed in. See `docs/portal-api.md` for what
/// is being asked for.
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
    final Uint8List? photo = ref.watch(studentPhotoProvider).value;

    return ColoredBox(
      color: UColor.bg,
      child: CustomScrollView(
        slivers: <Widget>[
          ProfilePhotoHeader(
            // Before the first sync there may be no name — the tab's own word
            // stands in rather than an empty bar.
            name: student?.displayName ?? l10n.profileTitle,
            subtitle: _trimmed(student?.group),
            photo: photo,
          ),
          URefreshControl(onRefresh: () => resync(ref)),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s16,
              USpace.screenX,
              USpace.s40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                if (data != null && data.isOffline) ...<Widget>[
                  OfflineNote(
                    syncedAt: data.syncedAt,
                    now: ref.watch(nowProvider)(),
                  ),
                  const SizedBox(height: USpace.s16),
                ],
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
                    padding: const EdgeInsets.symmetric(horizontal: USpace.s4),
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

/// The value, or null when the portal said nothing worth putting on a row.
String? _trimmed(String? value) {
  final String text = (value ?? '').trim();
  return text.isEmpty ? null : text;
}

/// What the portal knows about them, one fact to a row.
///
/// The student code earns the first row: it is what the university identifies
/// them by, what every form and every exam hall asks for, and the only thing
/// on the screen that says *which account* is signed in — which matters on a
/// phone that has been handed to a friend. Tapping it copies it, because the
/// next thing anybody does with a student code is type it into something else.
///
/// The group is not here: it is the line under the name on the photo, where a
/// student recognises themselves by it. A fact shown twice on one screen is a
/// fact the reader has to check for differences.
class _Identity extends StatelessWidget {
  const _Identity({required this.student, required this.l10n});

  final StudentProfile student;
  final L l10n;

  @override
  Widget build(BuildContext context) => UListSection(
    children: <Widget>[
      UDetailRow(
        // The portal's own student id where it sent one, and what they signed
        // in with where it did not — which on this portal is the same number
        // anyway. The label is the one the university uses on every form and
        // at every exam hall door, so the row reads as the thing a student is
        // being asked for rather than as an app's internal name for them.
        value: student.studentId ?? student.username,
        caption: l10n.profileStudentId,
        tabular: true,
        onTap: () => _copy(context, student.studentId ?? student.username),
      ),
      if (student.speciality case final String speciality)
        UDetailRow(
          value: speciality,
          caption: l10n.profileSpeciality,
          onTap: () => _copy(context, speciality),
        ),
      if (student.year case final String year)
        UDetailRow(value: year, caption: l10n.profileCourse),
    ],
  );

  Future<void> _copy(BuildContext context, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      showUToast(context, l10n.profileCopied, success: true);
    }
  }
}
