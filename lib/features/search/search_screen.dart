import 'package:flutter/services.dart' show TextCapitalization;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../design/components/lesson_row.dart';
import '../../design/components/pressable.dart';
import '../../design/components/text_field.dart';
import '../../design/haptics.dart';
import '../../design/icons.dart';
import '../../design/squircle.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../domain/search.dart';
import '../../l10n/app_localizations.dart';
import '../shared/lesson_sheet.dart';

/// Opens search.
///
/// A pushed page rather than a sheet: a sheet with the keyboard up leaves room
/// for about two results, and finding a class is the whole point. It returns
/// nothing — a result is read where it is found, in a sheet over the results,
/// and the screen behind search never changes under it.
Future<void> openTimetableSearch(BuildContext context) =>
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        pageBuilder: (BuildContext context, _, _) => const SearchScreen(),
        // The theme's Cupertino page transition drives the slide; this only
        // has to let the page behind stay visible while it does.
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

/// Finding a class by subject, teacher or room.
///
/// Today and Week answer "what is now" and "what is this week". Neither answers
/// "when is my next Sociology" or "which room is Pirakova in on Friday", and
/// the only way to find out was to swipe. Everything here is already in the
/// local cache, so this needs no network and works offline.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Tapping a result opens the lesson: the day it is on, the room, the
  /// teacher, the code and that lesson's register entry.
  ///
  /// It used to jump to the day instead, which answered "when" and threw away
  /// everything else the search had already found — and left no way to read a
  /// class four weeks out without navigating to it. The results stay behind
  /// the sheet, so closing it carries on searching.
  Future<void> _open(SearchHit hit) async {
    UHaptics.selection();
    await showLessonSheet(context, hit.lesson);
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final StudentContext? data = ref.watch(studentContextProvider).value;
    final DateTime now = ref.watch(nowProvider)();
    final String query = _query.text.trim();

    final List<SearchHit> hits = data == null || query.isEmpty
        ? const <SearchHit>[]
        : searchTimetable(
            data: data.data,
            query: query,
            from: now,
          );

    return ColoredBox(
      color: UColor.bg,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                USpace.s8,
                USpace.s8,
                USpace.screenX,
                USpace.s12,
              ),
              child: Row(
                children: <Widget>[
                  UPressable(
                    onTap: () => Navigator.of(context).pop(),
                    haptic: UPressHaptic.selection,
                    child: const Padding(
                      // 48dp of touch target around a 24dp icon.
                      padding: EdgeInsets.all(USpace.s12),
                      child: Icon(
                        UIcons.back,
                        size: 24,
                        color: UColor.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: UTextField(
                      controller: _query,
                      hint: l10n.searchHint,
                      autofocus: true,
                      textCapitalization: TextCapitalization.none,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: query.isEmpty
                  ? _Message(title: l10n.searchPrompt)
                  : hits.isEmpty
                  ? _Message(
                      title: l10n.searchNothing(query),
                      subtitle: l10n.searchNothingSub,
                    )
                  : _Results(hits: hits, onOpen: _open),
            ),
          ],
        ),
      ),
    );
  }
}

/// The results, one card per date, so a Thursday class reads as Thursday's.
class _Results extends StatelessWidget {
  const _Results({required this.hits, required this.onOpen});

  final List<SearchHit> hits;
  final ValueChanged<SearchHit> onOpen;

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final DateFormat heading = DateFormat('EEEE, d MMMM', locale);

    // Already date-ordered, so grouping is a single pass.
    final List<(DateTime, List<SearchHit>)> groups =
        <(DateTime, List<SearchHit>)>[];
    for (final SearchHit hit in hits) {
      if (groups.isEmpty || groups.last.$1 != hit.date) {
        groups.add((hit.date, <SearchHit>[hit]));
      } else {
        groups.last.$2.add(hit);
      }
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        USpace.screenX,
        USpace.s4,
        USpace.screenX,
        USpace.s40 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: USpace.s20),
      itemBuilder: (BuildContext context, int i) {
        final (DateTime date, List<SearchHit> group) = groups[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(
                left: USpace.s4,
                bottom: USpace.s8,
              ),
              // Sentence case: eyebrows are the only uppercase text in the app.
              child: Text(
                heading.format(date),
                style: UText.footnote.copyWith(color: UColor.textSecondary),
              ),
            ),
            USurface(
              padding: const EdgeInsets.symmetric(horizontal: USpace.s16),
              child: Column(
                children: <Widget>[
                  for (final SearchHit hit in group)
                    ULessonRow(
                      lesson: hit.lesson,
                      onTap: () => onOpen(hit),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A line of text where results would be. No illustration: an empty search is
/// a normal state on the way to a full one, not an event worth drawing.
class _Message extends StatelessWidget {
  const _Message({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      USpace.screenX,
      USpace.s32,
      USpace.screenX,
      USpace.s32,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: UText.subheadline.copyWith(color: UColor.textSecondary),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: USpace.s4),
          Text(
            subtitle!,
            style: UText.subheadline.copyWith(color: UColor.textTertiary),
          ),
        ],
      ],
    ),
  );
}
