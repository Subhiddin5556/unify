import 'package:flutter/widgets.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../icons.dart';
import '../tokens.dart';

/// What the register says about one lesson, in the corner of its row.
///
/// The shape carries the meaning and the colour is spent only where it buys
/// something. A green tick, a red cross, a yellow dot and a blue dot — one per
/// state — would turn a week of lessons into a traffic light, and blue already
/// means *next* everywhere else in the app, so an excused lesson would read as
/// the one coming up.
///
/// So: a tick for present, drawn quietly because being where you should be is
/// the ordinary case; a cross in `danger` for absent, which is the one state
/// worth a colour; a clock for late; a dash for excused; and **nothing at all**
/// for a lesson nobody has marked, which is most of a semester most of the time
/// and must never look like a problem.
class UAttendanceMark extends StatelessWidget {
  const UAttendanceMark({
    super.key,
    required this.status,
    required this.l10n,
    this.size = 18,
  });

  final AttendanceStatus status;
  final L l10n;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String label)? mark = switch (status) {
      AttendanceStatus.present => (
        UIcons.check,
        UColor.textSecondary,
        l10n.statusPresent,
      ),
      AttendanceStatus.absent => (
        UIcons.close,
        UColor.danger,
        l10n.statusAbsent,
      ),
      AttendanceStatus.late => (
        UIcons.late,
        UColor.textSecondary,
        l10n.statusLate,
      ),
      AttendanceStatus.excused => (
        UIcons.excused,
        UColor.textTertiary,
        l10n.statusExcused,
      ),
      AttendanceStatus.notMarked => null,
    };

    if (mark == null) {
      // Not a gap: the row keeps the same width whether the register has
      // reached this lesson or not, so a week does not reflow as teachers
      // fill it in.
      return SizedBox(width: size, height: size);
    }

    return SizedBox(
      width: size,
      height: size,
      child: Semantics(
        label: mark.$3,
        child: Icon(mark.$1, size: size, color: mark.$2),
      ),
    );
  }
}
