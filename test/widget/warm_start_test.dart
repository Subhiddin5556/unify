import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/repository.dart';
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
/// when you relaunch". `docs/architecture.md` promises the opposite — render from cache
/// immediately, sync behind it — but the provider awaited the network before
/// emitting anything and reached the cache only when that threw. So the
/// offline-first promise held only when the device was actually offline.
const StudentProfile _student = StudentProfile(
  username: '210145',
  name: 'Shahzod Karimov',
  group: 'CS-2A',
);

DatedLesson _lesson(String subject) => DatedLesson(
  // kFixedNow is Monday 5 October 2026.
  date: DateTime(2026, 10, 5),
  start: const LocalTime(9, 30),
  end: const LocalTime(10, 20),
  subject: subject,
  courseCode: 'CS 201',
  room: '204',
);

TimetableData _data(String subject) => TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
  dated: <DatedLesson>[_lesson(subject)],
);

/// A repository whose sync never finishes until told.
class _SlowRepository extends FakeRepository {
  _SlowRepository({required super.data}) : super(student: _student);

  final Completer<void> network = Completer<void>();

  @override
  Future<SyncOutcome> sync({bool force = false}) async {
    await network.future;
    return super.sync(force: force);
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
    final _SlowRepository repository =
        _SlowRepository(data: _data('Fresh from the server'))
          ..warm = StudentSnapshot(
            student: _student,
            data: _data('Already on disk'),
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
    final _SlowRepository repository =
        _SlowRepository(data: _data('Fresh from the server'))
          ..warm = StudentSnapshot(
            student: _student,
            data: _data('Already on disk'),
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

  testWidgets('a first sign-in has nothing cached, so it waits', (
    WidgetTester tester,
  ) async {
    // Nothing on disk is the one case where waiting is the honest answer.
    final _SlowRepository repository = _SlowRepository(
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
