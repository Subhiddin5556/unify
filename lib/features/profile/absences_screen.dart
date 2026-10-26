import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';

/// Opens the list of missed lessons.
Future<void> openAbsences(BuildContext context) =>
    Navigator.of(context).push<void>(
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
              ).animate(
                CurvedAnimation(parent: animation, curve: UMotion.easeOut),
              ),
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

    final List<SubjectAbsences> subjects = absencesBySubject(timetable.dated);

    // What the portal itself counts, which is what Profile shows. Where it is
    // higher than the lessons this list can name, the difference is said out
    // loud rather than left as two numbers that disagree.
    final int official =
        timetable.absenceHours ??
        overallAttendance(timetable.subjects).absences.round();
    final int dated = countedAbsences(subjects);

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
            sliver: subjects.isEmpty
                ? SliverToBoxAdapter(child: _Nothing(l10n: l10n))
                : SliverList.separated(
                    itemCount: subjects.length + (official > dated ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: USpace.s16),
                    itemBuilder: (BuildContext context, int i) =>
                        i < subjects.length
                        ? _Subject(subject: subjects[i], l10n: l10n)
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(
                              USpace.s4,
                              USpace.s8,
                              USpace.s4,
                              0,
                            ),
                            child: Text(
                              l10n.absencesUndated(dated, official),
                              style: UText.footnote.copyWith(
                                color: UColor.textTertiary,
                              ),
                            ),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// One subject, and every lesson of it that was missed.
class _Subject extends StatelessWidget {
  const _Subject({required this.subject, required this.l10n});

  final SubjectAbsences subject;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final DateFormat day = DateFormat('EEEE, d MMMM', locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: USpace.s4, bottom: USpace.s8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  subject.label,
                  style: UText.headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: USpace.s8),
              // The count in danger red: it is the one number on this screen a
              // student is judged on, and the rows below are what it is made of.
              Text(
                l10n.absencesSubjectCount(subject.count),
                style: UText.subheadline.copyWith(color: UColor.danger).tabular,
              ),
            ],
          ),
        ),
        USurface(
          padding: const EdgeInsets.symmetric(
            horizontal: USpace.s16,
            vertical: USpace.s4,
          ),
          child: Column(
            children: <Widget>[
              for (final DatedLesson lesson in subject.lessons)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: USpace.s12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(day.format(lesson.date), style: UText.body),
                            if (lesson.teacher case final String teacher
                                when teacher.trim().isNotEmpty) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                teacher,
                                style: UText.footnote.copyWith(
                                  color: UColor.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: USpace.s12),
                      Text(
                        lesson.start.format(),
                        style: UText.subheadline
                            .copyWith(color: UColor.textSecondary)
                            .tabular,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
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
