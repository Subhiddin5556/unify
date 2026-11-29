/// One graded component of a course: a midterm, an exam, a quiz inside one.
///
/// The portal sends these as a **flat list in post-order** — a parent's
/// children come immediately before the parent — and [GradeNode.tree] is what
/// turns that back into a shape. Nothing here keys off [name]: `Exam` appears
/// both as a top-level component and as a child of Midterm 1 in the same
/// course, so a map by name would silently lose one of them.
final class GradeNode {
  const GradeNode({
    required this.name,
    required this.maxScore,
    required this.percent,
    required this.depth,
    this.isMultiple = false,
    this.isLeaf = true,
    this.isComputed = false,
    this.isAdminRoot = false,
    this.gradedOn,
    this.score,
    this.scorePct,
    this.children = const <GradeNode>[],
  });

  final String name;

  /// What this component is marked out of, on its own scale. 100 everywhere
  /// seen so far, but the portal sends it, so it is not assumed.
  final double maxScore;

  /// How much of **its parent** this component is worth. The top-level
  /// components of a course sum to 100.
  final double percent;

  /// 0 for a top-level component, 1 for its children, and so on.
  final int depth;

  /// Meaning not confirmed by DII IT — see the open questions in `api.md`.
  /// Carried through so the day it means something nothing has to be re-read.
  final bool isMultiple;

  /// True when this is marked directly rather than computed from children.
  final bool isLeaf;

  /// True when the score is worked out from the children below it.
  final bool isComputed;

  /// True for an official component — Midterm 1, Midterm 2, Exam.
  final bool isAdminRoot;

  /// When the mark was given. **Null even for a graded component**: MATH 108
  /// has 100 on Midterm 1 and no date at all, so this is optional on screen.
  final DateTime? gradedOn;

  /// The raw mark, on this component's own scale. Null until it is graded.
  final double? score;

  /// The same mark as a percentage, 0–100. Null until it is graded.
  final int? scorePct;

  final List<GradeNode> children;

  bool get isGraded => scorePct != null;

  /// What this component contributes to its parent's hundred.
  ///
  /// An ungraded component contributes nothing — not "nothing yet", nothing.
  /// That is the whole reason a course can read 25 while the student has 83%
  /// of everything marked so far.
  double get earned => isGraded ? scorePct! * percent / 100 : 0;

  /// What is still winnable here. Zero once a mark exists, good or bad.
  double get open => isGraded ? 0 : percent;

  /// What was available here and is gone.
  double get lost => isGraded ? percent - earned : 0;

  /// Rebuilds the tree from the portal's flat post-order list.
  ///
  /// Walks once, and whenever a non-leaf arrives takes every node already
  /// seen that sits exactly one level deeper as its children. Works at any
  /// depth; the nodes left on the stack at the end are the top level, in the
  /// order the portal sent them.
  ///
  /// No live account has produced a nested course yet, so this is tested
  /// against the worked example in `api.md` rather than against the portal.
  static List<GradeNode> tree(List<GradeNode> flat) {
    final List<GradeNode> stack = <GradeNode>[];
    for (final GradeNode node in flat) {
      if (node.isLeaf) {
        stack.add(node);
        continue;
      }
      final List<GradeNode> kids = <GradeNode>[];
      while (stack.isNotEmpty && stack.last.depth == node.depth + 1) {
        kids.insert(0, stack.removeLast());
      }
      stack.add(node.withChildren(kids));
    }
    return List<GradeNode>.unmodifiable(stack);
  }

  GradeNode withChildren(List<GradeNode> kids) => GradeNode(
    name: name,
    maxScore: maxScore,
    percent: percent,
    depth: depth,
    isMultiple: isMultiple,
    isLeaf: isLeaf,
    isComputed: isComputed,
    isAdminRoot: isAdminRoot,
    gradedOn: gradedOn,
    score: score,
    scorePct: scorePct,
    children: List<GradeNode>.unmodifiable(kids),
  );
}

/// What the portal says about a finished course: `B+ (87)`.
typedef FinalGrade = ({String? letter, double points, bool inProgress});

/// One course in one semester's mark book.
final class GradeCourse {
  const GradeCourse({
    required this.code,
    required this.title,
    required this.teacher,
    required this.section,
    required this.controlType,
    required this.credits,
    required this.components,
    this.finalRaw,
  });

  /// `CS 105`, or null when the portal sent a name it could not be split from.
  final String? code;

  /// `Information technology`.
  final String title;

  final String teacher;

  /// `For CS1 AI1` — which teaching group this is. Kept, shown nowhere: it
  /// tells a student nothing they do not already know.
  final String section;

  /// `exam`, or `pass` for a pass/fail course. Other values are possible and
  /// are an open question for DII IT.
  final String controlType;

  final double credits;

  /// Top-level components, in the portal's own order.
  final List<GradeNode> components;

  /// `IP (25)`, `B+ (87)`, or **null** — Physical Education has no final at
  /// all, because there is nothing to put a number on.
  final String? finalRaw;

  /// A course marked pass/fail rather than out of a hundred.
  bool get isPassFail => controlType.trim().toLowerCase() == 'pass';

  /// Points already earned, worked out from the components.
  ///
  /// This agrees with the portal's own [finalRaw] figure on every course
  /// checked, rounding included. It exists separately because the bar on
  /// screen needs the unrounded number and the per-component split, which
  /// `IP (25)` does not carry.
  double get earned {
    double total = 0;
    for (final GradeNode node in components) {
      total += node.earned;
    }
    return total;
  }

  /// The best this course can still finish on: what is banked, plus every
  /// component not yet marked.
  ///
  /// The portal does not send this and it is the most useful number on the
  /// screen — "4 of 100" and "can still reach 74" are the same fact and
  /// completely different news.
  double get ceiling {
    double total = earned;
    for (final GradeNode node in components) {
      total += node.open;
    }
    return total;
  }

  /// Points that were available and are gone. `100 - ceiling`, in effect.
  double get lost {
    double total = 0;
    for (final GradeNode node in components) {
      total += node.lost;
    }
    return total;
  }

  bool get hasMark => components.any((GradeNode n) => n.isGraded);

  /// True when marks have been lost, so the course can no longer finish on
  /// a hundred.
  ///
  /// Worth saying out loud on the list, because the running total alone
  /// cannot distinguish "4 points so far" from "4 points and 26 gone". A
  /// *letter* — "can no longer reach a B" — would need DII's grade table,
  /// which no endpoint publishes, so the app names the number it can prove.
  bool get hasLostGround => !isPassFail && lost > 0.5;

  /// [finalRaw], read. Null when the portal sent nothing or something new.
  ///
  /// Parsed defensively on purpose: no account has produced a *finished*
  /// course yet, so the letter half of this has never been seen with a real
  /// value. Anything that does not match is left to [finalRaw] so a student
  /// sees the portal's own words rather than a blank.
  FinalGrade? get finalGrade {
    final String raw = (finalRaw ?? '').trim();
    if (raw.isEmpty) return null;
    final RegExpMatch? match = _finalPattern.firstMatch(raw);
    if (match == null) return null;
    final String head = match.group(1)!;
    final double? points = double.tryParse(match.group(2)!);
    if (points == null) return null;
    return (
      letter: head == 'IP' ? null : head,
      points: points,
      inProgress: head == 'IP',
    );
  }

  /// The number to put on screen: the portal's if it sent one, else ours.
  ///
  /// The registry is the authority on a student's marks. Ours is only a
  /// fallback for a reply that arrives without a final, and for the pass/fail
  /// courses that never have one.
  double get points => finalGrade?.points ?? earned;

  static final RegExp _finalPattern = RegExp(
    r'^([A-Z][+-]?|IP)\s*\((\d+(?:\.\d+)?)\)$',
  );
}

/// One semester of the mark book.
final class GradeSemester {
  const GradeSemester({
    required this.id,
    required this.name,
    required this.isActive,
    required this.courses,
    this.academicYear,
    this.half,
  });

  final int id;

  /// `2026-2027 · 1`. Shown exactly as the portal writes it: the format is
  /// the registry's, and inventing a prettier one would stop it matching the
  /// web portal a student may be comparing against.
  final String name;

  /// The year [name] opens with — 2026 for `2026-2027 · 1`.
  ///
  /// Null when the portal writes the name some other way, which is the whole
  /// reason [GradeBook.numbering] has a fallback.
  final int? academicYear;

  /// Which half of that year the name ends with: 1 or 2.
  final int? half;

  /// The semester being taught now. Opened first.
  final bool isActive;

  final List<GradeCourse> courses;

  double get credits {
    double total = 0;
    for (final GradeCourse course in courses) {
      total += course.credits;
    }
    return total;
  }
}

/// Everything `grades/` returns.
final class GradeBook {
  const GradeBook({
    this.semesters = const <GradeSemester>[],
    this.available = true,
    this.syncedAt,
    this.fromCache = false,
  });

  /// What the app shows when the portal has no such endpoint, or the reply
  /// could not be read. Distinct from "no marks yet", which is a semester
  /// with courses and no scores in them.
  static const GradeBook unavailable = GradeBook(available: false);

  final List<GradeSemester> semesters;

  /// False when the portal answered 404, or something that was not grades.
  final bool available;

  /// When these marks came off the portal.
  final DateTime? syncedAt;

  /// True when the portal could not be reached and this came off the disk.
  ///
  /// Shown, not hidden. A student looking at marks on a train is entitled to
  /// know whether they are looking at this morning's or last Tuesday's —
  /// and the alternative the app used to offer was an empty screen saying
  /// "no marks yet", which is worse than stale and also untrue.
  final bool fromCache;

  bool get isEmpty => semesters.isEmpty;

  /// Which semester to open on, as an index into [semesters].
  ///
  /// The active one, else the last — a student opening the app between
  /// semesters wants the one that just finished, not their first year.
  /// `-1` when there are none, which the screen reads as nothing to show.
  int get activeIndex {
    for (int i = 0; i < semesters.length; i++) {
      if (semesters[i].isActive) return i;
    }
    return semesters.isEmpty ? -1 : semesters.length - 1;
  }

  /// Which semester of the degree each entry is: `[1, 2, 3]`.
  ///
  /// **The portal does not say.** `grades/` returns a list, and the list is
  /// whatever the registry happens to hold for this student — often only the
  /// one they are in. Numbering it by position was therefore wrong for every
  /// student past their first year: a second-year in their third semester
  /// opened the app and read "Semester 1", because their third semester was
  /// the first row in the list.
  ///
  /// So it is worked out instead, from two things the portal does say: the
  /// academic year in each semester's own name, and [courseYear] from
  /// `profile/`. The year a student started is the active semester's academic
  /// year less the years they have done, and from there every semester in the
  /// list numbers itself:
  ///
  /// ```text
  /// third semester   "2027-2028 · 1", course_year 2
  ///   started 2027 - (2 - 1) = 2026
  ///   number  (2027 - 2026) × 2 + 1 = 3
  /// ```
  ///
  /// Falls back to counting from one — the old behaviour, right for a first
  /// year and no worse than before for anyone else — when the portal has not
  /// given enough to do better: no course year, a name in an unfamiliar
  /// shape, or an answer that comes out nonsensical.
  List<int> numbering(int? courseYear) {
    final List<int> positional = <int>[
      for (int i = 0; i < semesters.length; i++) i + 1,
    ];

    final int active = activeIndex;
    if (active < 0 || courseYear == null || courseYear < 1) {
      return positional;
    }
    final int? year = semesters[active].academicYear;
    final int? half = semesters[active].half;
    if (year == null || half == null) {
      return positional;
    }

    final int started = year - (courseYear - 1);
    final List<int> numbers = <int>[];
    for (final GradeSemester semester in semesters) {
      final int? y = semester.academicYear;
      final int? h = semester.half;
      if (y == null || h == null) {
        return positional;
      }
      final int number = (y - started) * 2 + h;
      // A degree has no semester zero. Anything that lands there means one of
      // the two inputs is lying, and a wrong number confidently displayed is
      // worse than a dull one.
      if (number < 1) {
        return positional;
      }
      numbers.add(number);
    }
    return List<int>.unmodifiable(numbers);
  }

  /// The semester to open on, as a semester rather than an index.
  ///
  /// Always [activeIndex]'s. It used to fall back to the *first* semester
  /// where [activeIndex] falls back to the last, which meant that between
  /// semesters — when the portal marks none of them active — the screen
  /// showed the semester that just finished while everything reading this
  /// looked at the student's first year. The mark-alert check reads this, so
  /// a fourth-year student would have been told about marks from 2023.
  GradeSemester? get current {
    final int i = activeIndex;
    return i < 0 ? null : semesters[i];
  }
}

// ───────────────────────────────────────────────────────────────────────────
// The study plan — `curriculum/`
// ───────────────────────────────────────────────────────────────────────────

/// One course on the study plan, finished or in progress.
final class PlannedCourse {
  const PlannedCourse({
    required this.code,
    required this.name,
    required this.credits,
    required this.controlType,
    this.grade,
    this.numericScore,
    this.previewScore,
    this.displayScore,
    this.gpaPoints,
    this.isPassing,
  });

  final String code;
  final String name;
  final double credits;
  final String controlType;

  /// `C+` once finished, `IP` while in progress, and **null** for a pass/fail
  /// course, which the live data shows rather than the `IP` `api.md` implies.
  final String? grade;

  /// Set only when the course is finished.
  final int? numericScore;

  /// The running score while the course is in progress.
  final int? previewScore;

  /// The portal's own "show this one" field: [numericScore] when finished,
  /// [previewScore] while not.
  final int? displayScore;

  /// Null while in progress, which is why it is also the test for whether a
  /// course counts towards a GPA.
  final double? gpaPoints;

  final bool? isPassing;

  bool get inProgress => grade == 'IP';
  bool get isFinished => gpaPoints != null;
}

/// One semester of the study plan.
final class PlanSemester {
  const PlanSemester({required this.number, required this.courses});

  final int number;
  final List<PlannedCourse> courses;
}

/// Everything `curriculum/` returns.
final class StudyPlan {
  const StudyPlan({
    this.turn,
    this.speciality = '',
    this.semesters = const <PlanSemester>[],
    this.available = true,
    this.portalGpa,
    this.portalGpaScale,
    this.syncedAt,
    this.fromCache = false,
  });

  static const StudyPlan unavailable = StudyPlan(available: false);

  /// Year of study, or intake turn — an open question for DII IT.
  final int? turn;

  /// `Computer science (2026)`.
  final String speciality;

  final List<PlanSemester> semesters;
  final bool available;

  /// When this came off the portal, and whether it came off the disk.
  /// See [GradeBook.fromCache].
  final DateTime? syncedAt;
  final bool fromCache;

  /// A grade point average the portal worked out itself.
  ///
  /// No endpoint sends one today — the average below is computed from the
  /// per-course points because there is nothing else to use. If the registry
  /// ever publishes its own figure it is read here and shown in preference:
  /// the registry's arithmetic is the one a student is actually judged on,
  /// and two numbers that disagree by a hundredth would be worse than one.
  final double? portalGpa;

  /// The scale that figure is on, when the portal names it.
  final double? portalGpaScale;

  bool get isEmpty => semesters.isEmpty;

  /// The grade point average, weighted by credits.
  ///
  /// **Computed here because no endpoint publishes it.** Only finished
  /// courses count: a course still in progress has no `gpa_points`, and
  /// counting it as zero would drag every first-year student's average to
  /// the floor for the whole semester.
  ///
  /// Never verified against real data — no account seen has a finished
  /// course — so this is written to the rule DII IT gave and not to an
  /// observed number.
  Gpa get gpa {
    double weighted = 0;
    double credits = 0;
    double highest = 0;
    for (final PlanSemester semester in semesters) {
      for (final PlannedCourse course in semester.courses) {
        final double? points = course.gpaPoints;
        if (points == null || course.credits <= 0) continue;
        weighted += points * course.credits;
        credits += course.credits;
        if (points > highest) highest = points;
      }
    }

    if (portalGpa != null) {
      return Gpa(
        cumulative: portalGpa,
        scale: portalGpaScale ?? _scaleFor(highest),
      );
    }
    if (credits <= 0) return const Gpa();
    return Gpa(cumulative: weighted / credits, scale: _scaleFor(highest));
  }

  /// Which scale the points are on.
  ///
  /// Read off the data rather than written in, because no endpoint publishes
  /// it: anything above 4 can only be a five-point scale. Four otherwise,
  /// which is what the one worked example in `api.md` implies — C+ scoring
  /// 2.33 is the four-point value, not the five-point one.
  ///
  /// The blind spot is a five-point scale on which this student has never
  /// scored above 4. A figure labelled "out of 4" would then be wrong, which
  /// is why the scale is always printed beside the number instead of being
  /// left for the reader to assume.
  static double _scaleFor(double highest) => highest > 4 ? 5 : 4;
}

/// The grade point average, with the scale beside it.
final class Gpa {
  const Gpa({this.current, this.cumulative, this.scale});

  /// This semester.
  final double? current;

  /// The whole degree so far.
  final double? cumulative;

  /// Out of 4, or out of 5, worked out from the points themselves.
  ///
  /// Not on screen: the GPA card shows the figure alone, by request. It is
  /// kept because it is part of what the reply means — a 3.72 out of 5 is
  /// not a 3.72 out of 4 — and because the day the portal publishes a scale
  /// of its own, this is where it lands.
  final double? scale;

  bool get isEmpty => current == null && cumulative == null;
}

/// The same book, marked as having come out of the cache.
///
/// An extension rather than a `copyWith`: these two fields are the only ones
/// anything ever rewrites, and a full `copyWith` on a model this size is
/// surface nobody needs.
extension GradeBookCache on GradeBook {
  GradeBook asCached(DateTime? at) => GradeBook(
    semesters: semesters,
    available: available,
    syncedAt: at,
    fromCache: true,
  );

  GradeBook asFresh(DateTime at) =>
      GradeBook(semesters: semesters, available: available, syncedAt: at);
}

/// See [GradeBookCache].
extension StudyPlanCache on StudyPlan {
  StudyPlan asCached(DateTime? at) => StudyPlan(
    turn: turn,
    speciality: speciality,
    semesters: semesters,
    available: available,
    portalGpa: portalGpa,
    portalGpaScale: portalGpaScale,
    syncedAt: at,
    fromCache: true,
  );

  StudyPlan asFresh(DateTime at) => StudyPlan(
    turn: turn,
    speciality: speciality,
    semesters: semesters,
    available: available,
    portalGpa: portalGpa,
    portalGpaScale: portalGpaScale,
    syncedAt: at,
  );
}
