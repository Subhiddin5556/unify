import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/notification_preferences.dart';
import '../../design/components/large_title_scaffold.dart';
import '../../design/components/pressable.dart';
import '../../design/components/refresh.dart';
import '../../design/illustrations/illustrations.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../services/marks/mark_alerts.dart';
import '../profile/grades_cards.dart' show formatMark;
import '../shared/offline_note.dart';
import 'course_screen.dart';
import 'weight_bar.dart';

/// Every course this semester, and what each one is worth so far.
///
/// One row per course: the code, the name, the points banked, and the bar
/// that shows how those points sit inside the hundred. Nothing else — the
/// lecturer, the credits and the component breakdown are a tap away, and a
/// list that carries them all is a list nobody reads.
class GradesScreen extends ConsumerStatefulWidget {
  const GradesScreen({super.key, this.visible = true});

  /// Whether the student is actually looking at this tab.
  ///
  /// The shell keeps all five tabs alive in an `IndexedStack`, so being built
  /// is not being seen: without this, marks fetched during a launch spent
  /// entirely on Today would be written down as read. It decides one thing —
  /// whether a mark on this screen counts as having been announced.
  final bool visible;

  @override
  ConsumerState<GradesScreen> createState() => _GradesScreenState();
}

/// A course scoring under this is one to do something about.
///
/// Twenty of a hundred, with two thirds of the course still unmarked, is a
/// first midterm that went badly — and the only number on this screen worth
/// singling out. Everything above it is an ordinary semester.
const double kNeedsWorkBelow = 20;

class _GradesScreenState extends ConsumerState<GradesScreen> {
  /// Which semester's chip is selected, by index into the portal's list.
  /// Null until the first build picks the active one.
  int? _semester;

  /// Whether the list is filtered down to the courses under
  /// [kNeedsWorkBelow]. A filter, not a sort: the question it answers is
  /// "what do I need to do something about", and the answer is shorter than
  /// the list.
  bool _needsWork = false;

  /// The chip for the semester being shown, so it can be scrolled into view.
  final GlobalKey _activeChip = GlobalKey();

  /// Whether that has been done. Once per visit: after the first look the
  /// row is the student's to scroll, and yanking it back would be rude.
  bool _broughtIntoView = false;

  /// The book whose marks have been written down as seen.
  ///
  /// The book rather than a flag, so a mark that lands while the screen is
  /// open — a pull-to-refresh — is recorded too. `build` runs on every chip
  /// tap; this changes only when the provider yields something new.
  GradeBook? _recorded;

  /// Which year of their degree the student is in, as `profile/` states it.
  ///
  /// A string there — "1", or on another portal "1st" — so the digits are
  /// what is read. Null when the profile has not arrived or does not say,
  /// which `GradeBook.numbering` treats as "count from one".
  int? _courseYear() {
    final StudentProfile? student =
        ref.watch(studentContextProvider).value?.student ??
        ref.watch(sessionProvider).value?.student;
    final String digits = RegExp(r'\d+').stringMatch(student?.year ?? '') ?? '';
    return digits.isEmpty ? null : int.tryParse(digits);
  }

  /// Adds everything marked in [book] to the announced record.
  ///
  /// Merged rather than replaced, because this screen only ever sees one
  /// semester and the record is allowed to remember more than one.
  Future<void> _recordSeen(GradeBook book) async {
    try {
      final Set<String> keys = allMarkKeys(book);
      if (keys.isEmpty) {
        return;
      }
      final MarksToldStore told = ref.read(marksToldStoreProvider);
      await told.save(<String>{...await told.load(), ...keys});
    } on Object {
      // Everything here: a phone with no preferences behind it costs one
      // duplicate notification, and must not cost the screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final AsyncValue<GradeBook> async = ref.watch(gradesProvider);
    final GradeBook book = async.value ?? const GradeBook();

    // The chips stay as more semesters arrive: a finished one does not
    // disappear because a new one started, which is the whole reason this is
    // a picker and not a title.
    //
    // What each one is *called* comes from the portal rather than from its
    // position in the list — see `GradeBook.numbering`. The student's year is
    // half of that answer, and it is on the profile the app already has.
    final List<GradeSemester> semesters = book.semesters;
    final List<int> numbers = book.numbering(_courseYear());
    final int index = _semester ?? book.activeIndex;
    final GradeSemester? semester = index >= 0 && index < semesters.length
        ? semesters[index]
        : null;

    // A fourth-year student has eight chips and opens on the eighth. The row
    // starts at its left edge, so without this the screen opens showing
    // "Semester 1" through "Semester 3" — none of them lit — above a list of
    // courses from a semester whose chip is off the right-hand side.
    if (!_broughtIntoView && semester != null) {
      _broughtIntoView = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? chip = _activeChip.currentContext;
        if (chip != null && chip.mounted) {
          Scrollable.ensureVisible(chip, alignment: 0.5);
        }
      });
    }

    // A mark read here is a mark the student has been told about. Without
    // this the background check finds it six hours later, decides it is news
    // and announces a midterm they looked at this morning. Only while this
    // tab is the one on screen — see [GradesScreen.visible].
    if (widget.visible &&
        !identical(_recorded, book) &&
        book.available &&
        semester != null) {
      _recorded = book;
      unawaited(_recordSeen(book));
    }

    final List<GradeCourse> all = semester?.courses ?? const <GradeCourse>[];
    final List<GradeCourse> courses = _needsWork
        ? all
              .where(
                (GradeCourse c) => !c.isPassFail && c.points < kNeedsWorkBelow,
              )
              .toList(growable: false)
        : all;

    return ColoredBox(
      color: UColor.bg,
      child: ULargeTitleScaffold(
        title: l10n.gradesTitle,
        slivers: <Widget>[
          URefreshControl(
            onRefresh: () async {
              // Forget first: a pull is "try now", and the 404 memory must
              // not out-argue it.
              await ref.read(repositoryProvider).retryMarks();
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
                    // One chip per semester, then the filter. A scrolling
                    // Row rather than a ListView: by the fourth year there
                    // are eight chips and a bare Row would overflow, but a
                    // ListView only builds the ones on screen — and the chip
                    // that has to be scrolled to is by definition one of the
                    // ones that is not.
                    SizedBox(
                      height: 32,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            for (
                              int i = 0;
                              i < semesters.length;
                              i++
                            ) ...<Widget>[
                              _Chip(
                                key: i == index ? _activeChip : null,
                                label: l10n.gradesSemesterChip('${numbers[i]}'),
                                // Not while the filter is on. The chips and
                                // the filter sit in one row and read as one
                                // set, so two of them lit at once looks like
                                // two answers to one question — and tapping
                                // the filter appeared to do nothing, because
                                // the semester stayed lit beside it.
                                on: i == index && !_needsWork,
                                onTap: () => setState(() {
                                  _semester = i;
                                  _needsWork = false;
                                }),
                              ),
                              const SizedBox(width: USpace.s8),
                            ],
                            _Chip(
                              label: l10n.gradesSortAttention,
                              on: _needsWork,
                              onTap: () =>
                                  setState(() => _needsWork = !_needsWork),
                            ),
                          ],
                        ),
                      ),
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
                  if (courses.isEmpty && _needsWork)
                    _Nothing(
                      title: l10n.gradesNoneNeedWork,
                      body: l10n.gradesNoneNeedWorkBody,
                    )
                  else
                    for (final GradeCourse course in courses) ...<Widget>[
                      _CourseRow(course: course, l10n: l10n),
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

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.on,
    required this.onTap,
    super.key,
  });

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

    // Centred, not right-aligned: "of 100" is narrower than the figure, and
    // hanging it off the right edge leaves the pair looking knocked over.
    // `center` is the Column default and the analyser says so, hence no
    // argument — the comment is the thing that has to survive.
    return Column(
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

/// Nothing matched the filter. Not an error, so not the full empty state.
class _Nothing extends StatelessWidget {
  const _Nothing({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: USpace.s32),
    child: Column(
      children: <Widget>[
        Text(title, style: UText.headline, textAlign: TextAlign.center),
        const SizedBox(height: USpace.s4),
        Text(
          body,
          style: UText.footnote.copyWith(color: UColor.textTertiary),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
