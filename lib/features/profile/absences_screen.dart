import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/attendance_mark.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/lesson_row.dart';
import '../../design/components/pressable.dart';
import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import '../shared/lesson_sheet.dart';

/// Opens the list of missed lessons.
Future<void> openAbsences(
  BuildContext context,
) => Navigator.of(context).push<void>(
  PageRouteBuilder<void>(
    pageBuilder: (BuildContext context, _, _) => const AbsencesScreen(),
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child,
        ) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: UMotion.easeOut)),
          child: FadeTransition(opacity: animation, child: child),
        ),
    transitionDuration: UMotion.standard,
    reverseTransitionDuration: UMotion.standard,
  ),
);

/// Which lessons were missed, in which subjects, on which days.
///
/// The attendance card answers "how much of the allowance is gone" with one
/// number, and the question a student asks next is *which ones* — usually
/// because the number is higher than they expected and they want to know
/// whether it is right. The register already has the answer on every lesson:
/// each entry the portal sends carries its own status, so a missed Tuesday is
/// a date, a time and the name of whoever took the class.
///
/// Read-only, like everything else from the portal, and offline: it is the
/// timetable that is already on the phone.
class AbsencesScreen extends ConsumerWidget {
  const AbsencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final StudentContext? data = ref.watch(studentContextProvider).value;
    final TimetableData timetable = data?.data ?? TimetableData.empty;

    final List<DatedLesson> missed = absencesInOrder(timetable.dated);

    // What the portal itself counts, which is what Profile shows. Where it is
    // higher than the lessons this list can name, the difference is said out
    // loud rather than left as two numbers that disagree.
    final CourseAttendance overall = overallAttendance(timetable.subjects);
    final int official = timetable.absenceHours ?? overall.absences.round();

    // The same rows that figure is summed from, worst subject first. The
    // portal's own `attendance_summary` where it sent one, the app's count
    // off the register where it did not — never a number written into the
    // app, and never a mixture of the two.
    final List<CourseAttendance> bySubject = absencesBySubject(
      timetable.subjects,
    );

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.absencesScreenTitle,
        leading: UPressable(
          onTap: () => Navigator.of(context).pop(),
          haptic: UPressHaptic.selection,
          semanticLabel: l10n.back,
          child: const Padding(
            padding: EdgeInsets.all(USpace.s12),
            child: Icon(UIcons.back, size: 24, color: UColor.textPrimary),
          ),
        ),
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.s8,
              USpace.screenX,
              USpace.s40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: missed.isEmpty && bySubject.isEmpty
                ? SliverToBoxAdapter(child: _Nothing(l10n: l10n))
                : SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // Two questions, two sections, each with its name on
                        // it. *How many, and in what* is the one a student
                        // asks of the figure on Profile: four in Physics is a
                        // different semester from one in each of four. *On
                        // which day* is the one they ask when they think a
                        // mark is wrong, which is the commonest reason this
                        // screen is opened at all. Neither answers the other,
                        // and running them together as a card with a list
                        // under it left the second looking like more of the
                        // first.
                        if (bySubject.isNotEmpty) ...<Widget>[
                          _SectionHeader(l10n.absencesBySubjectTitle),
                          _BySubject(subjects: bySubject, l10n: l10n),
                          const SizedBox(height: USpace.s32),
                        ],
                        if (missed.isNotEmpty) ...<Widget>[
                          _SectionHeader(l10n.absencesEveryOne(missed.length)),
                          USurface(
                            padding: const EdgeInsets.symmetric(
                              horizontal: USpace.s16,
                            ),
                            child: Column(
                              children: <Widget>[
                                for (
                                  int i = 0;
                                  i < missed.length;
                                  i++
                                ) ...<Widget>[
                                  if (i > 0)
                                    const ColoredBox(
                                      color: UColor.hairline,
                                      child: SizedBox(
                                        height: 1,
                                        width: double.infinity,
                                      ),
                                    ),
                                  _Missed(lesson: missed[i]),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (missed.isNotEmpty &&
                            official > missed.length) ...<Widget>[
                          const SizedBox(height: USpace.s12),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: USpace.s4,
                            ),
                            child: Text(
                              l10n.absencesUndated(missed.length, official),
                              style: UText.footnote.copyWith(
                                color: UColor.textTertiary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// A section's name, in the same quiet grey a grouped list uses for its own.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: USpace.s4, bottom: USpace.s8),
    child: Text(
      label,
      style: UText.footnote.copyWith(color: UColor.textSecondary),
    ),
  );
}

/// Where the absences came from: one row per subject, worst first.
///
/// The count is the portal's own per-subject figure, so the rows add up to the
/// figure on Profile — a breakdown that does not add up to the number it
/// breaks down is worse than none. Beside it, how many lessons that subject
/// has this semester, because one missed in twelve and one missed in sixty are
/// not the same news.
class _BySubject extends StatelessWidget {
  const _BySubject({required this.subjects, required this.l10n});

  final List<CourseAttendance> subjects;
  final L l10n;

  @override
  Widget build(BuildContext context) => USurface(
    padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
    child: Column(
      children: <Widget>[
        for (int i = 0; i < subjects.length; i++) ...<Widget>[
          if (i > 0)
            const ColoredBox(
              color: UColor.hairline,
              child: SizedBox(height: 1, width: double.infinity),
            ),
          _SubjectRow(subject: subjects[i], l10n: l10n),
        ],
      ],
    ),
  );
}

/// One subject, and how much of it was missed.
class _SubjectRow extends StatelessWidget {
  const _SubjectRow({required this.subject, required this.l10n});

  final CourseAttendance subject;
  final L l10n;

  /// The 6px dot `docs/design-system.md` allows a subject's colour to be used
  /// as — never a background, never the text.
  static const double _dot = 6;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: USpace.s12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: _dot,
              height: _dot,
              decoration: BoxDecoration(
                color: UColor.forSubject(subject.courseName),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: USpace.s12),
            Expanded(
              child: Text(
                subject.label,
                style: UText.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: USpace.s12),
            // One figure, not a column of two.
            //
            // This was "4 missed" with "of 44 lessons" stacked under it,
            // which put a second column of small grey numbers down the right
            // of the card and made every row two lines tall for one fact. A
            // fraction says both halves in the space of one, and tabular
            // figures keep the slashes under each other so the column reads
            // down.
            Text.rich(
              TextSpan(
                style: UText.body.tabular,
                children: <InlineSpan>[
                  TextSpan(text: '${subject.absences.round()}'),
                  if (subject.total > 0)
                    TextSpan(
                      text: ' / ${subject.total}',
                      style: UText.body.tabular.copyWith(
                        color: UColor.textTertiary,
                      ),
                    ),
                ],
              ),
              maxLines: 1,
            ),
          ],
        ),
        // How much of *this* subject is gone.
        //
        // The fraction says it exactly and the bar says it at a glance, which
        // are different jobs: four in a twelve-lesson seminar and four in a
        // sixty-lesson lecture course read the same as numbers and are not
        // remotely the same semester. The subject's own colour, as a 3px bar
        // on its own row — the one use `docs/design-system.md` allows it,
        // beside the 6px dot. Length carries the meaning; the colour is only
        // which subject this is.
        //
        // No green-amber-red here: the limit a student is judged on is for
        // the whole semester, not per subject, so a severity scale would be
        // the app inventing a rule the university does not have.
        if (subject.total > 0) ...<Widget>[
          const SizedBox(height: USpace.s8),
          Padding(
            padding: const EdgeInsets.only(left: _dot + USpace.s12),
            child: _Share(
              share: subject.absences / subject.total,
              color: UColor.forSubject(subject.courseName),
            ),
          ),
        ],
      ],
    ),
  );
}

/// The 3px bar under a subject: how much of it was missed.
class _Share extends StatelessWidget {
  const _Share({required this.share, required this.color});

  /// 0–1. More than 1 is not possible: the register cannot mark more absences
  /// than the subject has lessons.
  final double share;

  final Color color;

  @override
  Widget build(BuildContext context) {
    final double filled = share.clamp(0.0, 1.0);

    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 3,
        child: Row(
          children: <Widget>[
            if (filled > 0)
              Expanded(
                flex: (filled * 1000).round(),
                child: ColoredBox(color: color),
              ),
            if (filled < 1)
              Expanded(
                flex: ((1 - filled) * 1000).round(),
                child: const ColoredBox(color: UColor.surfaceHighest),
              ),
          ],
        ),
      ),
    );
  }
}

/// One missed lesson: the day it was, what it was, and who took it.
///
/// Built like a row on Week rather than like a line of a report, because it is
/// the same thing a student is looking at: the lesson's own colour down the
/// left, the hour in tabular figures, and a tap that opens the same detail
/// sheet Today and Week open. A list that named the lessons but would not let
/// you look at one was the odd screen out — every other place a lesson appears
/// in this app, it opens.
class _Missed extends StatelessWidget {
  const _Missed({required this.lesson});

  final DatedLesson lesson;

  /// Matches the time column on `ULessonRow`, so the two read as one family.
  static const double _barWidth = 3;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final String subject = lesson.courseCode == null
        ? lesson.subject
        : '${lesson.courseCode} ${lesson.subject}';
    final String teacher = (lesson.teacher ?? '').trim();
    final ResolvedLesson resolved = resolveLesson(lesson);

    return UPressable(
      onTap: () => showLessonSheet(context, resolved),
      haptic: UPressHaptic.selection,
      semanticLabel: subject,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: USpace.s12),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: ULessonRow.timeColumnWidth(context),
              child: Text(lesson.start.format(), style: ULessonRow.startStyle),
            ),
            const SizedBox(width: USpace.s12),
            // The subject's own colour, exactly as Week draws it — a 3px bar,
            // never a background and never the text.
            Container(
              width: _barWidth,
              height: 38,
              decoration: BoxDecoration(
                color: UColor.forSubject(lesson.subject),
                borderRadius: BorderRadius.circular(_barWidth / 2),
              ),
            ),
            const SizedBox(width: USpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // The day leads, because that is what tells one row from
                  // the next: this is a list of dates, not of subjects, and a
                  // student checking an absence is checking a day.
                  Text(
                    DateFormat('EEEE, d MMMM', locale).format(lesson.date),
                    style: UText.headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    teacher.isEmpty ? subject : '$subject  ·  $teacher',
                    style: UText.subheadline.copyWith(
                      color: UColor.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: USpace.s8),
            // The register's own mark, in the same corner Week puts it, so an
            // absence looks like an absence wherever it is read.
            UAttendanceMark(status: lesson.status, l10n: l10n),
          ],
        ),
      ),
    );
  }
}

/// Nobody has missed anything. Said in a line, with no illustration: it is the
/// ordinary state for most of a semester, not an achievement.
class _Nothing extends StatelessWidget {
  const _Nothing({required this.l10n});

  final L l10n;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: USpace.s24, left: USpace.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.absencesNone, style: UText.body),
        const SizedBox(height: USpace.s4),
        Text(
          l10n.absencesNoneSub,
          style: UText.subheadline.copyWith(color: UColor.textTertiary),
        ),
      ],
    ),
  );
}
