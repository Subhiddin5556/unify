import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../design/components/grouped_list.dart';
import '../../design/components/sheet.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/academic_period.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/resolve_day.dart';
import '../../l10n/app_localizations.dart';

/// Demo only: jump the clock to see a state without waiting for it.
///
/// Readme §12. Reached by long-pressing the Today title, which is invisible
/// unless you already know about it — and it does nothing outside demo mode.
Future<void> showTimeTravelSheet(BuildContext context, WidgetRef ref) {
  if (!UnifyConfig.demo) {
    return Future<void>.value();
  }
  return showUSheet<void>(
    context,
    title: L.of(context).timeTravelTitle,
    builder: (BuildContext context) => const _TimeTravelBody(),
  );
}

class _TimeTravelBody extends ConsumerWidget {
  const _TimeTravelBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L l10n = L.of(context);
    final ClockOffset clock = ref.read(clockOffsetProvider.notifier);
    final Duration offset = ref.watch(clockOffsetProvider);
    final DateTime now = ref.watch(nowProvider)();
    final StudentContext? data = ref.watch(studentContextProvider).value;
    final String locale = Localizations.localeOf(context).toLanguageTag();

    void jump(DateTime target) {
      clock.travelTo(target);
      Navigator.of(context).pop();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        USpace.screenX,
        0,
        USpace.screenX,
        USpace.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            offset == Duration.zero
                ? l10n.timeTravelSubtitle
                : l10n.timeTravelActive(
                    DateFormat('EEE d MMM, HH:mm', locale).format(now),
                  ),
            style: UText.footnote.copyWith(color: UColor.textSecondary),
          ),
          const SizedBox(height: USpace.s16),
          UListSection(
            children: <Widget>[
              UListRow(
                label: l10n.timeTravelNow,
                showChevron: false,
                onTap: () {
                  clock.reset();
                  Navigator.of(context).pop();
                },
              ),
              UListRow(
                label: l10n.timeTravelMorning,
                showChevron: false,
                onTap: () => jump(_at(_nextTeachingDay(now, data), 7, 15)),
              ),
              UListRow(
                label: l10n.timeTravelDuringClass,
                showChevron: false,
                onTap: () => jump(_duringALesson(now, data)),
              ),
              UListRow(
                label: l10n.timeTravelEvening,
                showChevron: false,
                onTap: () => jump(_at(_nextTeachingDay(now, data), 20, 10)),
              ),
              UListRow(
                label: l10n.timeTravelWeekend,
                showChevron: false,
                onTap: () => jump(_at(_nextWeekend(now), 10, 30)),
              ),
              // The exam session, which is the one week in the semester that
              // looks different from every other.
              if (_examWeek(data) case final DateTime exams)
                UListRow(
                  label: l10n.timeTravelExams,
                  showChevron: false,
                  onTap: () => jump(_at(exams, 9, 10)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static DateTime _at(DateTime day, int hour, int minute) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  /// The next day that actually has lessons, so "morning" isn't a Sunday.
  static DateTime _nextTeachingDay(DateTime from, StudentContext? data) {
    if (data == null) {
      return from;
    }
    for (int i = 0; i < 8; i++) {
      final DateTime day = Dates.addDays(from, i);
      if (_lessonsOn(day, data).isNotEmpty) {
        return day;
      }
    }
    return from;
  }

  /// Ten minutes into the first lesson of the next teaching day, so the hero
  /// shows a ring with a believable amount left.
  static DateTime _duringALesson(DateTime from, StudentContext? data) {
    final DateTime day = _nextTeachingDay(from, data);
    final List<ResolvedLesson> lessons = _lessonsOn(day, data);
    if (lessons.isEmpty) {
      return _at(day, 9, 40);
    }
    final ResolvedLesson first = lessons.first;
    return first.startsAt.add(const Duration(minutes: 10));
  }

  static DateTime _nextWeekend(DateTime from) {
    for (int i = 0; i < 8; i++) {
      final DateTime day = Dates.addDays(from, i);
      if (day.weekday == DateTime.sunday) {
        return day;
      }
    }
    return from;
  }

  static List<ResolvedLesson> _lessonsOn(DateTime day, StudentContext? data) {
    if (data == null) {
      return const <ResolvedLesson>[];
    }
    return resolveDay(date: day, data: data.data).lessons;
  }

  /// When the exams start, if the portal has published any.
  static DateTime? _examWeek(StudentContext? data) {
    final List<AcademicPeriod> periods =
        data?.data.periods ?? const <AcademicPeriod>[];
    return periods.isEmpty ? null : periods.last.startDate;
  }
}
