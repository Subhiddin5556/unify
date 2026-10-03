import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/router.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/preferences_session_store.dart';
import 'package:unify/data/session.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/features/admin/admin_shell.dart';
import 'package:unify/features/onboarding/welcome_screen.dart';
import 'package:unify/features/shell/student_shell.dart';
import 'package:unify/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/unify_test_app.dart';

/// Changing the admin code has to reach the phones it signed out.
///
/// Readme §6.1 says changing it signs out every other admin device. That
/// deleted the row server-side, but the device kept its own stored flag and
/// never asked again — so a revoked admin went on seeing the panel while every
/// write inside it failed. Found by looking at a live project where four
/// devices had unlocked admin mode and none of them could see a timetable.
final Course _course = Course(
  id: 'c1',
  shortName: 'CS-2A',
  title: 'Computer Science · Year 2 · Group A',
  updatedAt: DateTime(2026, 9),
);

final TimetableData _data = TimetableData(
  semester: Semester(
    id: 's1',
    name: 'Autumn',
    startDate: DateTime(2026, 9),
    endDate: DateTime(2026, 12, 20),
  ),
);

void main() {
  setUpAll(loadUnifyFonts);

  Future<void> launch(
    WidgetTester tester, {
    required Session stored,
    required bool? serverSays,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = kPhone * 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          repositoryProvider.overrideWithValue(
            FakeRepository(
              course_: _course,
              data: _data,
              stillAdmin: serverSays,
            ),
          ),
          sessionStoreProvider.overrideWithValue(InMemorySessionStore(stored)),
        ],
        child: Consumer(
          builder: (BuildContext context, WidgetRef ref, _) =>
              MaterialApp.router(
                theme: buildUnifyTheme(),
                locale: const Locale('en'),
                localizationsDelegates: L.localizationsDelegates,
                supportedLocales: L.supportedLocales,
                routerConfig: ref.watch(routerProvider),
                builder: (BuildContext context, Widget? child) =>
                    DefaultTextStyle(
                      style: UText.body,
                      child: child ?? const SizedBox.shrink(),
                    ),
              ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  const Session adminWhoJoined = Session(
    membership: Membership(courseId: 'c1'),
    isAdmin: true,
  );

  testWidgets('an admin the server has revoked falls back to the student app', (
    WidgetTester tester,
  ) async {
    await launch(tester, stored: adminWhoJoined, serverSays: false);

    expect(find.byType(StudentShell), findsOneWidget);
    expect(find.byType(AdminShell), findsNothing);
  });

  testWidgets('a revoked admin who never joined lands on the code screen', (
    WidgetTester tester,
  ) async {
    await launch(
      tester,
      stored: const Session(isAdmin: true),
      serverSays: false,
    );

    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('an admin the server still accepts stays in the panel', (
    WidgetTester tester,
  ) async {
    await launch(tester, stored: adminWhoJoined, serverSays: true);

    expect(find.byType(AdminShell), findsOneWidget);
  });

  testWidgets('being offline never signs an admin out', (
    WidgetTester tester,
  ) async {
    // null is "could not tell". An admin on a train keeps the panel.
    await launch(tester, stored: adminWhoJoined, serverSays: null);

    expect(find.byType(AdminShell), findsOneWidget);
  });

  testWidgets('Exit admin mode gives the admin up on the server too', (
    WidgetTester tester,
  ) async {
    // The device keeps one anonymous identity for its whole life, so exiting
    // without telling the server left the row that granted admin in place: no
    // amount of logging out changed anything anyone else could see.
    final FakeRepository repository = FakeRepository(
      course_: _course,
      data: _data,
      stillAdmin: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        // ignore: always_specify_types — Override is not exported.
        overrides: [
          nowProvider.overrideWithValue(() => kFixedNow),
          repositoryProvider.overrideWithValue(repository),
          sessionStoreProvider.overrideWithValue(
            InMemorySessionStore(adminWhoJoined),
          ),
        ],
        child: Consumer(
          builder: (BuildContext context, WidgetRef ref, _) =>
              MaterialApp.router(
                theme: buildUnifyTheme(),
                locale: const Locale('en'),
                localizationsDelegates: L.localizationsDelegates,
                supportedLocales: L.supportedLocales,
                routerConfig: ref.watch(routerProvider),
                builder: (BuildContext context, Widget? child) =>
                    DefaultTextStyle(
                      style: UText.body,
                      child: child ?? const SizedBox.shrink(),
                    ),
              ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(repository.gaveUpAdmin, isFalse, reason: 'nothing given up yet');

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit admin mode'));
    await tester.pumpAndSettle();

    expect(
      repository.gaveUpAdmin,
      isTrue,
      reason: 'the server must be told, not just this phone',
    );
    expect(find.byType(StudentShell), findsOneWidget);
  });
}
