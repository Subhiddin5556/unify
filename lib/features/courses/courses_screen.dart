import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/components/progress_ring.dart';
import '../../design/illustrations/illustrations.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../shared/offline_note.dart';
import 'subject_sheet.dart';

/// The subjects this student is taking, with their attendance and their marks.
///
/// The portal knows two things about a subject that a printed timetable never
/// could: how often you were there, and what you scored. Both belong together,
/// per subject, because that is the unit a student thinks in — "how am I doing
/// in Genetics" is one question, not two.
class CoursesScreen extends ConsumerWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final StudentContext? data = ref.watch(studentContextProvider).value;
    final List<CourseAttendance> subjects =
        data?.data.subjects ?? const <CourseAttendance>[];

    return ULargeTitleScaffold(
      title: l10n.coursesTitle,
      slivers: <Widget>[
        if (data != null && data.isOffline)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: USpace.screenX),
              child: OfflineNote(
                syncedAt: data.syncedAt,
                now: ref.watch(nowProvider)(),
              ),
            ),
          ),
        if (subjects.isEmpty)
          SliverToBoxAdapter(child: _Empty(l10n: l10n))
        else
          SliverPadding(
            padding: EdgeInsets.only(
              left: USpace.screenX,
              right: USpace.screenX,
              bottom: MediaQuery.paddingOf(context).bottom + USpace.s24,
            ),
            sliver: SliverList.separated(
              itemCount: subjects.length,
              separatorBuilder: (BuildContext context, int _) =>
                  const SizedBox(height: USpace.s12),
              itemBuilder: (BuildContext context, int index) {
                final CourseAttendance subject = subjects[index];
                return _SubjectCard(
                  subject: subject,
                  grades: data!.data.gradesFor(subject),
                  onTap: () => showSubjectSheet(
                    context,
                    subject: subject,
                    grades: data.data.gradesFor(subject),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// One subject: its code, its name, how often you were there, and the headline
/// mark if it has one.
class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    required this.subject,
    required this.grades,
    required this.onTap,
  });

  final CourseAttendance subject;
  final CourseGrades? grades;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final Color dot = UColor.forSubject(subject.courseName);

    return UPressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: UColor.surface,
          shape: USquircle.border(URadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(USpace.s16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        // The subject's colour, as a 6px dot. Readme §4.2: never
                        // as a background, never as text.
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: dot,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: USpace.s8),
                        if (subject.courseCode != null)
                          Text(
                            subject.courseCode!,
                            style: UText.caption1
                                .copyWith(color: UColor.textTertiary)
                                .tabular,
                          ),
                      ],
                    ),
                    const SizedBox(height: USpace.s4),
                    Text(
                      subject.courseName,
                      style: UText.headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: USpace.s12),
                    Text(_attendanceLine(l10n), style: UText.subheadline),
                    if (_secondLine(l10n) case final String line) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        line,
                        style: UText.footnote.copyWith(
                          color: UColor.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: USpace.s16),
              _Rate(subject: subject, grades: grades, l10n: l10n),
            ],
          ),
        ),
      ),
    );
  }

  String _attendanceLine(L l10n) {
    if (!subject.hasAnyRecord) {
      return l10n.attendanceNothingYet;
    }
    return l10n.attendanceOf(subject.attended, subject.expected);
  }

  String? _secondLine(L l10n) {
    if (!subject.hasAnyRecord) {
      return subject.total > 0 ? l10n.attendanceUnmarked(subject.notMarked) : null;
    }
    final List<String> parts = <String>[
      if (subject.absent > 0) l10n.attendanceMissed(subject.absent),
      if (subject.notMarked > 0) l10n.attendanceUnmarked(subject.notMarked),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// The percentage, as a ring.
///
/// Drawn in secondary text rather than in amber or blue: readme §4.1 gives
/// those two colours one meaning each — now and next — and an attendance figure
/// is neither. The ring is here because the number is the student's own and
/// worth seeing at a glance, not for decoration.
class _Rate extends StatelessWidget {
  const _Rate({required this.subject, required this.grades, required this.l10n});

  final CourseAttendance subject;
  final CourseGrades? grades;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final int? percent = subject.percent;
    if (percent == null) {
      // Nothing marked: a 0% ring would be a lie about a student who has
      // missed nothing.
      return const SizedBox(width: 56, height: 56);
    }

    return UProgressRing(
      progress: percent / 100,
      size: 56,
      stroke: 4,
      color: UColor.textSecondary,
      child: Text(
        '$percent',
        style: UText.subheadline
            .copyWith(fontWeight: FontWeight.w600)
            .tabular,
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.l10n});

  final L l10n;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: USpace.screenX,
      vertical: USpace.s40,
    ),
    child: Column(
      children: <Widget>[
        const UIllustration.semesterAhead(),
        const SizedBox(height: USpace.s16),
        Text(
          l10n.coursesEmptyTitle,
          style: UText.title3,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: USpace.s8),
        Text(
          l10n.coursesEmptyBody,
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
