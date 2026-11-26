import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/components/refresh.dart';
import '../../design/icons.dart';
import '../../design/illustrations/illustrations.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../profile/grades_cards.dart' show formatMark;
import '../shared/offline_note.dart';
import 'course_screen.dart';
import 'study_plan_screen.dart';
import 'weight_bar.dart';

/// Every course this semester, and what each one is worth so far.
///
/// One row per course: the code, the name, the points banked, and the bar
/// that shows how those points sit inside the hundred. Nothing else — the
/// lecturer, the credits and the component breakdown are a tap away, and a
/// list that carries them all is a list nobody reads.
class GradesScreen extends ConsumerStatefulWidget {
  const GradesScreen({super.key});

  @override
  ConsumerState<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends ConsumerState<GradesScreen> {
  /// Whether the courses with least room left come first.
  ///
  /// Off by default: the portal's order is alphabetical and predictable, and
  /// a list that opens in a different order every week is one a student has
  /// to re-read. The chip is there for the week they want to know what to
  /// worry about rather than what they got.
  bool _byAttention = false;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final AsyncValue<GradeBook> async = ref.watch(gradesProvider);
    final GradeBook book = async.value ?? const GradeBook();
    final GradeSemester? semester = book.current;
    final List<GradeCourse> courses = semester == null
        ? const <GradeCourse>[]
        : (_byAttention ? semester.byAttention : semester.courses);

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.gradesTitle,
        slivers: <Widget>[
          URefreshControl(
            onRefresh: () async {
              ref.invalidate(gradesProvider);
              await ref.read(gradesProvider.future);
            },
          ),
          // These marks came off the disk, because the portal could not be
          // reached. Said plainly: a student on a train is entitled to know
          // whether they are reading this morning's marks or last week's.
          if (book.fromCache)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: USpace.screenX),
                child: OfflineNote(
                  syncedAt: book.syncedAt,
                  now: ref.watch(nowProvider)(),
                ),
              ),
            ),
          if (semester != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  USpace.screenX,
                  0,
                  USpace.screenX,
                  USpace.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.gradesSummary(
                        '${semester.courses.length}',
                        formatMark(semester.credits),
                      ),
                      style: UText.footnote.copyWith(
                        color: UColor.textTertiary,
                      ),
                    ),
                    const SizedBox(height: USpace.s12),
                    Row(
                      children: <Widget>[
                        _SortChip(
                          label: l10n.gradesSortAZ,
                          on: !_byAttention,
                          onTap: () => setState(() => _byAttention = false),
                        ),
                        const SizedBox(width: USpace.s8),
                        _SortChip(
                          label: l10n.gradesSortAttention,
                          on: _byAttention,
                          onTap: () => setState(() => _byAttention = true),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if (semester == null)
            SliverToBoxAdapter(
              child: _Empty(
                // Loading looks the same as nothing, which is correct: both
                // are "we have not got it", and a spinner on a list that is
                // usually instant is a flicker rather than information.
                available: book.available && !async.isLoading,
                l10n: l10n,
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.only(
                left: USpace.screenX,
                right: USpace.screenX,
                bottom: MediaQuery.paddingOf(context).bottom + USpace.s24,
              ),
              sliver: SliverList.list(
                children: <Widget>[
                  for (final GradeCourse course in courses) ...<Widget>[
                    _CourseRow(course: course, l10n: l10n),
                    const SizedBox(height: USpace.s8),
                  ],
                  const SizedBox(height: USpace.s8),
                  const _StudyPlanLink(),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: onTap,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: on ? UColor.tint(UColor.now) : UColor.surface,
        borderRadius: BorderRadius.circular(URadius.chip),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          label,
          style: UText.footnote.copyWith(
            color: on ? UColor.now : UColor.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class _CourseRow extends StatelessWidget {
  const _CourseRow({required this.course, required this.l10n});

  final GradeCourse course;
  final L l10n;

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: () =>
        Navigator.of(context).push<void>(CourseGradesRoute(course: course)),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: UColor.surface,
        borderRadius: BorderRadius.circular(URadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 16),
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
                      if (course.code != null)
                        Text(
                          course.code!,
                          style: UText.caption2.copyWith(
                            color: UColor.textTertiary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(course.title, style: UText.headline),
                    ],
                  ),
                ),
                const SizedBox(width: USpace.s12),
                _Points(course: course, l10n: l10n),
              ],
            ),
            const SizedBox(height: USpace.s12),
            WeightBar(components: course.components),
            // Only on a course that has already lost marks. On every other
            // row it would be noise: a course at 30 of 30 can still reach
            // 100, which an absent line already says.
            if (course.hasLostGround) ...<Widget>[
              const SizedBox(height: USpace.s8),
              Text(
                l10n.gradesCanReach(formatMark(course.ceiling)),
                style: UText.caption1.copyWith(color: UColor.textTertiary),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// The figure on the right of a course row.
///
/// A pass/fail course gets a word instead of a number. "0 of 100" against a
/// course that cannot be failed on points would be alarming and wrong, and
/// Physical Education is exactly that course.
class _Points extends StatelessWidget {
  const _Points({required this.course, required this.l10n});

  final GradeCourse course;
  final L l10n;

  @override
  Widget build(BuildContext context) {
    if (course.isPassFail) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: UColor.surfaceHighest,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          child: Text(
            l10n.gradesPassFail,
            style: UText.caption2.copyWith(color: UColor.textSecondary),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Text(
          formatMark(course.points),
          style: UText.title2.copyWith(color: UColor.now).tabular,
        ),
        const SizedBox(height: 2),
        Text(
          l10n.gradesOfHundred,
          style: UText.caption2.copyWith(color: UColor.textTertiary),
        ),
      ],
    );
  }
}

class _StudyPlanLink extends StatelessWidget {
  const _StudyPlanLink();

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return UPressable(
      onTap: () => Navigator.of(context).push<void>(StudyPlanRoute()),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: UColor.surface,
          borderRadius: BorderRadius.circular(URadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 14, 13, 14),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.planOpen, style: UText.headline),
                    const SizedBox(height: 2),
                    Text(
                      l10n.planSubtitle,
                      style: UText.caption1.copyWith(
                        color: UColor.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(UIcons.chevron, size: 18, color: UColor.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.available, required this.l10n});

  /// False when the portal could not be reached, or has no grades endpoint.
  final bool available;

  final L l10n;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: USpace.screenX,
      vertical: USpace.s40,
    ),
    // Centred, with the illustration, the same as Updates. A sentence
    // left-aligned under a large title reads as a line of the list that
    // failed to load; in the middle of the screen it reads as the answer.
    child: Column(
      children: <Widget>[
        const UIllustration.semesterAhead(),
        const SizedBox(height: USpace.s16),
        Text(
          available ? l10n.gradesNothingYet : l10n.gradesUnavailableTitle,
          style: UText.title3,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: USpace.s8),
        Text(
          available ? l10n.gradesNothingYetBody : l10n.gradesUnavailableBody,
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
