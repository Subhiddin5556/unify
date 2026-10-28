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
            sliver: missed.isEmpty
                ? SliverToBoxAdapter(child: _Nothing(l10n: l10n))
                : SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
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
                        if (official > missed.length) ...<Widget>[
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

/// One missed lesson: the day it was, what it was, and who took it.
class _Missed extends StatelessWidget {
  const _Missed({required this.lesson});

  final DatedLesson lesson;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final String subject = lesson.courseCode == null
        ? lesson.subject
        : '${lesson.courseCode} ${lesson.subject}';
    final String teacher = (lesson.teacher ?? '').trim();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: USpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  DateFormat('EEEE, d MMMM', locale).format(lesson.date),
                  style: UText.body,
                ),
                const SizedBox(height: 2),
                Text(
                  teacher.isEmpty ? subject : '$subject  ·  $teacher',
                  style: UText.footnote.copyWith(color: UColor.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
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
