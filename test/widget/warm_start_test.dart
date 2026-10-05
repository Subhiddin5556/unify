import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/cache/timetable_codec.dart';
import 'package:unify/data/preferences_session_store.dart';
import 'package:unify/data/session.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/today/today_screen.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

/// Relaunching shows the timetable at once, not after a round trip.
///
/// Reported from the phone: "you do wait some time for the timetable to load
/// when you relaunch". Readme §10 promises the opposite — render from cache
/// immediately, sync behind it — but the provider awaited the network before
/// emitting anything and reached the cache only when that threw. So the
/// offline-first promise held only when the device was actually offline.
final Course _course = Course(
  id: 'c1',
  shortName: 'CS',
  title: 'Computer science',
  updatedAt: DateTime(2026, 9),
);

Lesson _lesson(String subject) => Lesson(
  id: subject,
  courseId: 'c1',
  weekday: DateTime.monday,
  start: const LocalTime(9, 30),
  end: const LocalTime(10, 20),
  subject: subject,
  room: '204',
);

TimetableData _data(String subject) => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
  lessons: <Lesson>[_lesson(subject)],
);

/// A repository whose network call never finishes until told.
class _SlowRepository extends FakeRepository {
  _SlowRepository({required super.course_, required super.data});

  final Completer<void> network = Completer<void>();

  @override
  Future<Course?> course(String courseId) async {
    await network.future;
    return course_;
  }

  @override
  Future<TimetableData> timetable(String courseId) async {
    await network.future;
    return data;
  }
}

Future<void> _launch(WidgetTester tester, _SlowRepository repository) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = kPhone * 2;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      // ignore: always_specify_types — Override is not exported.
      overrides: [
        nowProvider.overrideWithValue(() => kFixedNow),
        repositoryProvider.overrideWithValue(repository),
        sessionStoreProvider.overrideWithValue(
          InMemorySessionStore(
            const Session(membership: Membership(courseId: 'c1')),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildUnifyTheme(),
        locale: const Locale('en'),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: const TodayScreen(),
        builder: (BuildContext context, Widget? child) => DefaultTextStyle(
          style: UText.body,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(loadUnifyFonts);

  testWidgets('a relaunch paints yesterday\'s timetable before the network', (
    WidgetTester tester,
  ) async {
    final _SlowRepository repository = _SlowRepository(
      course_: _course,
      data: _data('Fresh from the server'),
    )..warm = CachedTimetable(
      course: _course,
      data: _data('Already on disk'),
      updates: const <UpdateItem>[],
      syncedAt: kFixedNow.subtract(const Duration(hours: 9)),
    );

    await _launch(tester, repository);

    // The network has not answered and will not until the test says so.
    expect(repository.network.isCompleted, isFalse);
    expect(
      find.text('Already on disk'),
      findsWidgets,
      reason: 'the cached timetable must be on screen before the fetch returns',
    );
  });

  testWidgets('and is replaced by the server once it answers', (
    WidgetTester tester,
  ) async {
    final _SlowRepository repository = _SlowRepository(
      course_: _course,
      data: _data('Fresh from the server'),
    )..warm = CachedTimetable(
      course: _course,
      data: _data('Already on disk'),
      updates: const <UpdateItem>[],
      syncedAt: kFixedNow.subtract(const Duration(hours: 9)),
    );

    await _launch(tester, repository);
    expect(find.text('Already on disk'), findsWidgets);

    repository.network.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Fresh from the server'), findsWidgets);
    expect(find.text('Already on disk'), findsNothing);
  });

  testWidgets('a first join has nothing cached, so it waits', (
    WidgetTester tester,
  ) async {
    // Nothing on disk is the one case where waiting is the honest answer.
    final _SlowRepository repository = _SlowRepository(
      course_: _course,
      data: _data('Fresh from the server'),
    );

    await _launch(tester, repository);
    expect(find.text('Fresh from the server'), findsNothing);

    repository.network.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Fresh from the server'), findsWidgets);
    // Today holds a clock timer that ticks to the next lesson boundary; let it
    // settle, or the binding fails the test for a timer still running.
    await tester.pump(const Duration(seconds: 1));
  });
}
