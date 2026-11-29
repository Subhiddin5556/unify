import 'package:flutter/widgets.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../tokens.dart';
import '../typography.dart';
import 'attendance_mark.dart';
import 'chips.dart';
import 'pressable.dart';

/// One lesson in a day. The same row appears on Today, on Week and in Search,
/// so a student is never shown two different versions of the same thing.
///
/// Layout: a tabular time column, the subject's 3px colour bar, then the subject
/// and its details. Past lessons fade to 40%; cancelled ones are struck through
/// and keep whatever note came with them.
class ULessonRow extends StatelessWidget {
  const ULessonRow({
    super.key,
    required this.lesson,
    this.onTap,
    this.onLongPress,
    this.isPast = false,
  });

  final ResolvedLesson lesson;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Fades the row. Driven by the clock, so the caller decides when.
  final bool isPast;

  /// How wide the time column is at the ordinary text size.
  ///
  /// It holds "08:00" in tabular figures, which is the widest thing it will
  /// ever be asked to hold, with a little air after it.
  static const double _timeColumn = 46;

  static const double _barWidth = 3;

  /// The same column, grown by however much this text actually grew.
  ///
  /// A fixed 46 broke "08:00" over two lines at 1.3× on a narrow phone — the
  /// row read "08:0" then "0", which is worse than useless on the one part of
  /// a timetable somebody is actually looking for. Nothing threw, because
  /// wrapping is not an overflow, so the accessibility tests had nothing to
  /// catch; `timeColumnWidth` is now asserted directly.
  ///
  /// **And it broke again, on a real phone, with the fix in place.** Scaling
  /// the *width* — `textScaler.scale(46)` — asks the scaler what a 46-point
  /// font becomes, which is not what happens to a 15-point one. Android's
  /// font scaling is a curve, not a multiplier: past a certain size it grows
  /// text more slowly, so at the system's larger settings the column grew by
  /// a few per cent while the time inside it grew by a third, and "08:30"
  /// wrapped its last digit onto a second line. A test with
  /// `TextScaler.linear` could never catch it, because a linear scaler
  /// multiplies both by the same number.
  ///
  /// So ask about the size the text is really set in, and grow the column by
  /// the same ratio.
  static double timeColumnWidth(BuildContext context) {
    final double size = startStyle.fontSize!;
    final double scaled = MediaQuery.textScalerOf(context).scale(size);
    return _timeColumn * (scaled / size);
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final Color subjectColor = UColor.forSubject(lesson.subject);
    final bool dimmed = isPast || lesson.isCancelled;

    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: USpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: timeColumnWidth(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(lesson.start.format(), style: startStyle),
                const SizedBox(height: 2),
                Text(lesson.end.format(), style: _endStyle),
              ],
            ),
          ),
          const SizedBox(width: USpace.s12),
          // The subject's colour, used only here and as a dot — never as a
          // background and never as text.
          Container(
            width: _barWidth,
            height: 38,
            decoration: BoxDecoration(
              color: subjectColor,
              borderRadius: BorderRadius.circular(_barWidth / 2),
            ),
          ),
          const SizedBox(width: USpace.s12),
          Expanded(
            child: _Details(lesson: lesson, l10n: l10n),
          ),
          // The register, in the corner furthest from the subject name so the
          // two never fight for the same pixels.
          UAttendanceMark(status: lesson.status, l10n: l10n),
        ],
      ),
    );

    final Widget content = dimmed
        ? Opacity(opacity: UColor.pastOpacity, child: row)
        : row;

    if (onTap == null && onLongPress == null) {
      return content;
    }
    return UPressable(
      onTap: onTap,
      onLongPress: onLongPress,
      haptic: UPressHaptic.selection,
      child: content,
    );
  }

  /// The start time's style, which is also the widest thing the time column
  /// ever has to hold — the accessibility tests measure against it.
  static TextStyle get startStyle => UText.subheadline
      .copyWith(fontWeight: FontWeight.w600, color: UColor.textPrimary)
      .tabular;

  /// Secondary, not tertiary. At 30% the end of a lesson was barely legible,
  /// so "08:00 / 09:20" read as one time with something faint under it rather
  /// than as a range.
  TextStyle get _endStyle =>
      UText.footnote.copyWith(color: UColor.textSecondary).tabular;
}

class _Details extends StatelessWidget {
  const _Details({required this.lesson, required this.l10n});

  final ResolvedLesson lesson;
  final L l10n;

  /// A lecture is the default and the commonest kind, so saying so on nearly
  /// every row is noise. Anything else is worth a chip.
  bool get _showsType => lesson.type != LessonType.lecture;

  @override
  Widget build(BuildContext context) {
    final List<Widget> changes = _changeChips(l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          lesson.subject,
          style: UText.headline.copyWith(
            decoration: lesson.isCancelled ? TextDecoration.lineThrough : null,
            decorationColor: UColor.textSecondary,
            decorationThickness: 1.5,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          _detailLine(l10n),
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (_showsType ||
            lesson.isCancelled ||
            lesson.isNew ||
            lesson.isRecitation ||
            changes.isNotEmpty) ...<Widget>[
          const SizedBox(height: USpace.s8),
          Wrap(
            spacing: USpace.s8,
            runSpacing: USpace.s8,
            children: <Widget>[
              // Neutral, not tinted: a lab is a fact about the lesson, not a
              // signal about it, and amber and blue already mean now and next.
              if (_showsType)
                UChip(
                  label: l10n.lessonType(lesson.type),
                  tone: UChipTone.neutral,
                ),
              if (lesson.isCancelled)
                UChip(label: l10n.lessonCancelled, tone: UChipTone.danger),
              // Neutral for the same reason as the type chip: "you need not
              // come" is a fact about the lesson, not an alert about it.
              if (lesson.isRecitation)
                UChip(label: l10n.lessonOptional, tone: UChipTone.neutral),
              if (lesson.isNew) UChip(label: l10n.lessonAdded),
              ...changes,
            ],
          ),
        ],
      ],
    );
  }

  /// "Room 204 · Lecture · Dr. Lee", skipping whatever isn't known.
  /// Where, then who. The lesson type used to sit between them and was the
  /// first thing to survive truncation, so rows read "Room 204 · Lecture · Dr.
  /// Elena V…" and lost the name. Type is the least useful of the three — and
  /// on most timetables it is "Lecture" on nearly every row — so it moved to a
  /// chip, and only appears when it is *not* a lecture.
  String _detailLine(L l10n) {
    final List<String> parts = <String>[
      if (lesson.room != null && lesson.room!.isNotEmpty)
        formatRoom(l10n, lesson.room!),
      if (lesson.teacher != null && lesson.teacher!.isNotEmpty) lesson.teacher!,
    ];
    return parts.join(' · ');
  }

  /// Amber chips reading "old → new", one per thing the last sync moved.
  List<Widget> _changeChips(L l10n) => <Widget>[
    if (lesson.timeChanged)
      UChip(
        label: l10n.changeArrow(
          lesson.previousStart!.format(),
          lesson.start.format(),
        ),
        tabularFigures: true,
      ),
    if (lesson.previousRoom != null)
      UChip(
        label: l10n.changeArrow(lesson.previousRoom!, lesson.room ?? '—'),
        tabularFigures: true,
      ),
  ];
}

/// The quiet line between two lessons: "20 min break".
class UBreakRow extends StatelessWidget {
  const UBreakRow({super.key, required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) => Padding(
    // Lines up with the lesson rows above and below, at any text size.
    padding: EdgeInsets.only(
      left: ULessonRow.timeColumnWidth(context) + USpace.s12,
      top: USpace.s4,
      bottom: USpace.s4,
    ),
    child: Row(
      children: <Widget>[
        Container(width: 3, height: 1, color: UColor.hairline),
        const SizedBox(width: USpace.s12),
        Text(
          L.of(context).breakMinutes(minutes),
          style: UText.footnote.copyWith(color: UColor.textTertiary),
        ),
      ],
    ),
  );
}

/// How a room is written out: `ROOM 404 · CS 2`.
///
/// The portal sends the number and the room's name in one string — `403 CS 1`,
/// `410 MATHS 1`, `413 CS LAB 1`, `SPORTS HALL` — and the whole of it used to
/// go on screen as it arrived. On the hero card that is a long, shapeless
/// thing to read at a glance between buildings, and the number, which is what
/// a student is actually looking for, had nothing marking it out.
///
/// So it is split. The number takes the word in front of it, the name follows
/// as its own short label, and a room with no number in it — `SPORTS HALL` —
/// is simply itself: "Room Sports Hall" is how nobody speaks.
///
/// Returns the two halves rather than a sentence so a caller can lay them out
/// as it likes; [formatRoom] is the one-line version.
({String number, String? name}) splitRoom(String room) {
  final String trimmed = room.trim();
  final RegExpMatch? match = RegExp(r'^(\d+[A-Za-z]?)\s*(.*)$')
      .firstMatch(trimmed);
  if (match == null) {
    // `SPORTS HALL`, `Lab 3`. No number to pull off the front, so there is
    // nothing to put the word "Room" in front of either: "Room Lab 3" is how
    // nobody speaks.
    return (number: '', name: trimmed.isEmpty ? null : trimmed);
  }
  final String name = match.group(2)!.trim();
  return (number: match.group(1)!, name: name.isEmpty ? null : name);
}

/// `ROOM 404`, or `SPORTS HALL` when the portal named no number.
///
/// The number alone, for the timeline rows, where this shares a line with the
/// teacher's name and every character it spends is one the name loses.
String formatRoom(L l10n, String room) {
  final ({String number, String? name}) parts = splitRoom(room);
  if (parts.number.isEmpty) {
    return (parts.name ?? '').toUpperCase();
  }
  return l10n.roomNumber(parts.number).toUpperCase();
}

/// `ROOM 404 · CS 2` — the number, and what the room is called.
///
/// For the hero card, which has one lesson on it and the space to say which
/// of the two computer labs it is. A student who knows the building navigates
/// by `CS 2` faster than by `404`.
String formatRoomWithName(L l10n, String room) {
  final ({String number, String? name}) parts = splitRoom(room);
  final String numbered = formatRoom(l10n, room);
  if (parts.number.isEmpty || parts.name == null) {
    return numbered;
  }
  return '$numbered · ${parts.name!.toUpperCase()}';
}
