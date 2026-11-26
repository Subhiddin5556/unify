import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/refresh.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../profile/grades_cards.dart' show formatMark;

/// Opens the whole degree over the Grades list.
class StudyPlanRoute extends PageRouteBuilder<void> {
  StudyPlanRoute()
    : super(
        pageBuilder: (BuildContext context, _, _) => const StudyPlanScreen(),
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

/// Every semester of the degree, with the final result for anything finished.
///
/// Where the Grades screen is this semester in detail, this is the whole
/// plan at a glance — the shape a student checks when they want to know how
/// far through they are, not how they did last week.
class StudyPlanScreen extends ConsumerWidget {
  const StudyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final StudyPlan plan =
        ref.watch(studyPlanProvider).value ?? const StudyPlan();
    final Gpa gpa = plan.gpa;

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.planTitle,
        slivers: <Widget>[
          URefreshControl(
            onRefresh: () async {
              ref.invalidate(studyPlanProvider);
              await ref.read(studyPlanProvider.future);
            },
          ),
          if (plan.speciality.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  USpace.screenX,
                  0,
                  USpace.screenX,
                  USpace.s16,
                ),
                child: Text(
                  plan.speciality,
                  style: UText.footnote.copyWith(color: UColor.textTertiary),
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
                _GpaBlock(gpa: gpa, l10n: l10n),
                const SizedBox(height: USpace.s24),
                for (final PlanSemester semester in plan.semesters) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(bottom: USpace.s8, left: 2),
                    child: Text(
                      l10n.planSemester('${semester.number}'),
                      style: UText.eyebrow.copyWith(color: UColor.textTertiary),
                    ),
                  ),
                  for (final PlannedCourse course in semester.courses)
                    _PlanRow(course: course, l10n: l10n),
                  const SizedBox(height: USpace.s24),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The average, or an honest blank.
class _GpaBlock extends StatelessWidget {
  const _GpaBlock({required this.gpa, required this.l10n});

  final Gpa gpa;
  final L l10n;

  @override
  Widget build(BuildContext context) => DecoratedBox(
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
                // A dash, not a zero. Nothing has finished, so there is no
                // average — and 0.00 would read as the worst possible one.
                gpa.cumulative == null ? '—' : formatMark(gpa.cumulative!),
                style: UText.title1.copyWith(color: UColor.now).tabular,
              ),
              if (gpa.scale != null && gpa.cumulative != null) ...<Widget>[
                const SizedBox(width: USpace.s8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    l10n.gpaOutOf(formatMark(gpa.scale!)),
                    style: UText.subheadline.copyWith(
                      color: UColor.textTertiary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (gpa.cumulative == null) ...<Widget>[
            const SizedBox(height: USpace.s8),
            Text(
              l10n.planGpaNone,
              style: UText.footnote.copyWith(color: UColor.textSecondary),
            ),
          ],
        ],
      ),
    ),
  );
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.course, required this.l10n});

  final PlannedCourse course;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    // A pass/fail course has no grade at all in the reply — not "IP", null —
    // so the badge is chosen on the control type, not on the missing letter.
    final bool passFail = course.controlType.trim().toLowerCase() == 'pass';
    final String? badge = passFail
        ? l10n.planPass
        : (course.inProgress ? l10n.planInProgress : course.grade);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(course.code, style: UText.callout),
                    const SizedBox(height: 2),
                    Text(
                      course.name,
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
                    course.displayScore?.toString() ?? '—',
                    style: course.displayScore == null
                        ? UText.callout
                              .copyWith(color: UColor.textTertiary)
                              .tabular
                        : UText.callout.copyWith(color: UColor.now).tabular,
                  ),
                  if (badge != null) ...<Widget>[
                    const SizedBox(height: 3),
                    _Badge(text: badge, quiet: passFail),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 11),
          const ColoredBox(
            color: UColor.hairline,
            child: SizedBox(height: 1, width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.quiet});

  final String text;
  final bool quiet;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: quiet ? UColor.surfaceHighest : UColor.tint(UColor.now),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Text(
        text,
        style: UText.caption2.copyWith(
          color: quiet ? UColor.textSecondary : UColor.now,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    ),
  );
}
