import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';

import '../../design/components/large_title_scaffold.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../domain/timetable_data.dart';
import '../../l10n/app_localizations.dart';
import '../profile/grades_cards.dart' show formatMark;
import 'weight_bar.dart';

/// Opens one course's marks over whatever is on screen.
///
/// A pushed page rather than a sheet: the component list is as long as the
/// course has parts, and a nested course can run past what a sheet holds
/// without scrolling inside a scroll.
class CourseGradesRoute extends PageRouteBuilder<void> {
  CourseGradesRoute({required GradeCourse course})
    : super(
        pageBuilder: (BuildContext context, _, _) =>
            CourseGradesScreen(course: course),
        transitionsBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondary,
              Widget child,
            ) => SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: UMotion.easeOut),
                  ),
              child: FadeTransition(opacity: animation, child: child),
            ),
        transitionDuration: UMotion.standard,
      );
}

/// One course: what has been banked, what is left, and where each point came
/// from.
class CourseGradesScreen extends ConsumerWidget {
  const CourseGradesScreen({super.key, required this.course});

  final GradeCourse course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);

    // The attendance for *this* course, if the portal reported it per
    // course. The thing that actually stops a student sitting an exam is
    // attendance, and until now it lived on a different screen from the
    // marks it would cost them.
    //
    // Only the count: the allowance the app knows (`absenceLimit`) is a
    // semester total across every course, so "12 bars you from this exam"
    // would be a claim the data does not support.
    final TimetableData? data = ref.watch(studentContextProvider).value?.data;
    final int? absences = _absencesFor(data, course);

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: course.title,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                USpace.screenX,
                0,
                USpace.screenX,
                USpace.s16,
              ),
              child: Text(
                // Code, who teaches it, how much it is worth. The teaching
                // group the portal also sends is left out: a student knows
                // which group they are in.
                <String>[
                  if (course.code != null) course.code!,
                  if (course.teacher.isNotEmpty) course.teacher,
                  l10n.gradesSummaryCredits(formatMark(course.credits)),
                ].join(' · '),
                style: UText.footnote.copyWith(color: UColor.textTertiary),
              ),
            ),
          ),
          if (absences != null && absences > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  USpace.screenX,
                  0,
                  USpace.screenX,
                  USpace.s12,
                ),
                child: Text(
                  l10n.gradesAbsences('$absences'),
                  style: UText.caption1.copyWith(color: UColor.textSecondary),
                ),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.only(
              left: USpace.screenX,
              right: USpace.screenX,
              bottom: MediaQuery.paddingOf(context).bottom + USpace.s24,
            ),
            sliver: SliverList.list(
              children: <Widget>[
                if (!course.isPassFail) _Headline(course: course, l10n: l10n),
                const SizedBox(height: USpace.s12),
                for (final GradeNode node in course.components) ...<Widget>[
                  _Component(node: node, l10n: l10n),
                  const SizedBox(height: USpace.s8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The figure, the bar, and the sentence that stops the figure being read as
/// a verdict.
class _Headline extends StatelessWidget {
  const _Headline({required this.course, required this.l10n});

  final GradeCourse course;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    final double open = course.ceiling - course.earned;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: UColor.surface,
        borderRadius: BorderRadius.circular(URadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  formatMark(course.points),
                  style: UText.largeTitle.copyWith(color: UColor.now).tabular,
                ),
                const SizedBox(width: USpace.s8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    l10n.gradesSoFar,
                    style: UText.subheadline.copyWith(
                      color: UColor.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: USpace.s16),
            WeightBar(components: course.components, height: 8),
            // Only worth saying while something is still unmarked. Once the
            // course is finished the figure above is the whole story.
            if (open > 0) ...<Widget>[
              const SizedBox(height: USpace.s12),
              Text(
                l10n.gradesCeiling(
                  formatMark(open),
                  formatMark(course.ceiling),
                  formatMark(course.earned),
                ),
                style: UText.footnote.copyWith(color: UColor.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Component extends StatelessWidget {
  const _Component({required this.node, required this.l10n, this.inset = 0});

  final GradeNode node;
  final L l10n;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final List<String> meta = <String>[
      l10n.gradesWeight(formatMark(node.percent)),
      // A date only when there is one. MATH 108 is marked 100 with no date
      // at all, so this line cannot assume a graded component has been
      // stamped — and "not graded" would be a lie for it.
      if (node.gradedOn != null)
        DateFormat('d MMM', locale).format(node.gradedOn!)
      else if (!node.isGraded)
        l10n.gradesNotGraded,
    ];

    return Padding(
      padding: EdgeInsets.only(left: inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: UColor.surface,
              borderRadius: BorderRadius.circular(URadius.input),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(node.name, style: UText.headline),
                        const SizedBox(height: 2),
                        Text(
                          meta.join(' · '),
                          style: UText.caption1.copyWith(
                            color: UColor.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: USpace.s12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        node.isGraded
                            ? l10n.gradesScoreOf(
                                formatMark(node.score ?? 0),
                                formatMark(node.maxScore),
                              )
                            : '—',
                        style: node.isGraded
                            ? UText.headline.tabular
                            : UText.subheadline
                                  .copyWith(color: UColor.textTertiary)
                                  .tabular,
                      ),
                      const SizedBox(height: 2),
                      // The second number, and the reason this screen exists:
                      // 83 out of 100 is not 83 points of the course.
                      Text(
                        node.isGraded
                            ? l10n.gradesContributes(formatMark(node.earned))
                            : l10n.gradesToPlayFor(formatMark(node.percent)),
                        style: UText.caption2.copyWith(
                          color: node.isGraded
                              ? UColor.now
                              : UColor.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // A computed component's parts, indented under it. No live account
          // has one yet; the shape is the portal's own and is tested.
          for (final GradeNode child in node.children) ...<Widget>[
            const SizedBox(height: USpace.s4),
            _Component(node: child, l10n: l10n, inset: inset + USpace.s16),
          ],
        ],
      ),
    );
  }
}

/// This course's absences, matched on the code the portal uses in both
/// places. Null when the portal reported attendance only as a total, which
/// is the shape some replies have.
int? _absencesFor(TimetableData? data, GradeCourse course) {
  final String? code = course.code;
  if (data == null || code == null) return null;
  for (final CourseAttendance row in data.attendance) {
    if (row.courseCode == code) return row.absent;
  }
  return null;
}
