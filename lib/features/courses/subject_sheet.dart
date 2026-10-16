import 'package:flutter/widgets.dart';

import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// One subject in full: the whole register, and every mark.
///
/// The card on Courses answers "how am I doing"; this answers "show me". The
/// counts are given as counts rather than as a chart, because five numbers are
/// five numbers and a pie of them would be decoration.
Future<void> showSubjectSheet(
  BuildContext context, {
  required CourseAttendance subject,
  CourseGrades? grades,
}) => showUSheet<void>(
  context,
  title: subject.courseName,
  builder: (BuildContext context) =>
      _SubjectSheet(subject: subject, grades: grades),
);

class _SubjectSheet extends StatelessWidget {
  const _SubjectSheet({required this.subject, this.grades});

  final CourseAttendance subject;
  final CourseGrades? grades;

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: USpace.screenX,
        right: USpace.screenX,
        bottom: MediaQuery.paddingOf(context).bottom + USpace.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (subject.courseCode != null)
            Text(
              subject.courseCode!,
              style: UText.footnote
                  .copyWith(color: UColor.textTertiary)
                  .tabular,
            ),
          const SizedBox(height: USpace.s20),
          _attendance(l10n),
          const SizedBox(height: USpace.s24),
          _marks(l10n),
        ],
      ),
    );
  }

  Widget _attendance(L l10n) {
    final int? percent = subject.percent;

    return UListSection(
      header: l10n.attendanceHeading,
      // Said plainly, because a percentage over three marked lessons is not a
      // fact about the semester.
      footer: percent != null && subject.isMostlyUnmarked
          ? l10n.attendanceTooEarly
          : null,
      children: <Widget>[
        if (percent != null)
          UListRow(
            label: l10n.attendanceAttended(percent),
            value: l10n.attendanceOf(subject.attended, subject.expected),
            showChevron: false,
          ),
        if (subject.present > 0)
          UListRow(
            label: l10n.statusPresent,
            value: '${subject.present}',
            showChevron: false,
          ),
        if (subject.absent > 0)
          UListRow(
            label: l10n.statusAbsent,
            value: '${subject.absent}',
            showChevron: false,
          ),
        if (subject.late > 0)
          UListRow(
            label: l10n.statusLate,
            value: '${subject.late}',
            showChevron: false,
          ),
        if (subject.excused > 0)
          UListRow(
            label: l10n.statusExcused,
            value: '${subject.excused}',
            showChevron: false,
          ),
        if (subject.notMarked > 0)
          UListRow(
            label: l10n.statusNotMarked,
            value: '${subject.notMarked}',
            showChevron: false,
          ),
      ],
    );
  }

  Widget _marks(L l10n) {
    final CourseGrades? course = grades;
    final List<GradeEntry> entries = course?.entries ?? const <GradeEntry>[];

    if (course == null || (!course.isMarked && entries.isEmpty)) {
      return UListSection(
        header: l10n.marksHeading,
        children: <Widget>[
          UListRow(label: l10n.marksNone, showChevron: false),
        ],
      );
    }

    return UListSection(
      header: l10n.marksHeading,
      children: <Widget>[
        for (final GradeEntry entry in entries)
          UListRow(
            label: entry.title,
            value: _markOf(entry, l10n),
            showChevron: false,
          ),
        if (course.isMarked)
          UListRow(
            label: l10n.marksHeading,
            value: _totalOf(course, l10n),
            showChevron: false,
          ),
      ],
    );
  }

  String _markOf(GradeEntry entry, L l10n) {
    if (!entry.isMarked) {
      return l10n.marksAwaited;
    }
    final String? letter = entry.letter;
    if (letter != null) {
      return letter;
    }
    final double? max = entry.max;
    final String score = _number(entry.score!);
    return max == null ? score : l10n.marksOutOf(score, _number(max));
  }

  String _totalOf(CourseGrades course, L l10n) {
    final String? letter = course.letter;
    if (course.score == null) {
      return letter ?? l10n.marksAwaited;
    }
    final String score = _number(course.score!);
    final String value = course.max == null
        ? score
        : l10n.marksOutOf(score, _number(course.max!));
    return letter == null ? value : '$value · $letter';
  }

  /// 38 rather than 38.0, and 4.5 rather than 4.50 — marks are written the way
  /// a register writes them.
  static String _number(double value) =>
      value == value.roundToDouble() ? value.round().toString() : value.toString();
}
