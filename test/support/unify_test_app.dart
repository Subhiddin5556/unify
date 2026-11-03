import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/app/theme.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/design/typography.dart';
import 'package:unify/domain/exam_periods.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/l10n/app_localizations.dart';

import 'fake_repository.dart';
import 'sample_semester.dart';

/// Loads the bundled Inter faces into the test binding.
///
/// Without this, every test renders text as blank boxes, which makes widget
/// tests pass while looking like nothing and makes rendered previews useless.
/// The files are read straight from disk because tests have no asset bundle.
Future<void> loadUnifyFonts() async {
  const Map<String, List<String>> families = <String, List<String>>{
    'Inter': <String>[
      'Inter-Regular.ttf',
      'Inter-Medium.ttf',
      'Inter-SemiBold.ttf',
      'Inter-Bold.ttf',
    ],
    'InterDisplay': <String>[
      'InterDisplay-SemiBold.ttf',
      'InterDisplay-Bold.ttf',
    ],
    // Loading these proves the vendored codepoints match the font: a wrong one
    // renders as a tofu box rather than failing.
    'Phosphor': <String>['Phosphor.ttf'],
    'PhosphorFill': <String>['Phosphor-Fill.ttf'],
  };

  for (final MapEntry<String, List<String>> family in families.entries) {
    final FontLoader loader = FontLoader(family.key);
    for (final String file in family.value) {
      final Uint8List bytes = File('assets/fonts/$file').readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// Gives the async preferences API somewhere to write inside a test.
///
/// `SharedPreferencesAsync()` throws in its constructor when no platform is
/// registered, which no amount of care inside the store can catch — so a screen
/// that records when the feed was last read fails before it renders. Call this
/// from `setUpAll` in any test that pumps the shell.
void useInMemoryPreferences() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// A typical phone, in logical pixels.
const Size kPhone = Size(390, 844);

/// Pumps [child] inside the real app theme and localisations.
///
/// Tests exercise the same `ThemeData` the app ships, so a theme regression
/// shows up here rather than on a phone.
Future<void> pumpUnify(
  WidgetTester tester,
  Widget child, {
  Size size = kPhone,
  double devicePixelRatio = 2,
  double textScale = 1,
  TextScaler? textScaler,
  Widget Function(Widget app)? wrap,
}) async {
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = size * devicePixelRatio;
  addTearDown(tester.view.reset);

  final Widget app = _unifyApp(
    child,
    scaler: textScaler ?? TextScaler.linear(textScale),
  );
  // The wrapper goes *outside* MaterialApp, where main.dart puts ProviderScope.
  // Nesting it inside as the home widget looks equivalent and is not: a pushed
  // route builds under the Navigator, above the home widget, so a screen that
  // reaches for a provider from a pushed page throws "No ProviderScope found"
  // in a test while working perfectly in the app.
  await tester.pumpWidget(wrap == null ? app : wrap(app));
}

Widget _unifyApp(Widget child, {required TextScaler scaler}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildUnifyTheme(),
  // The app's own, so a test overscrolls exactly as a phone does: without it
  // the default physics clamp, and a pull in a test moves nothing.
  scrollBehavior: const UnifyScrollBehavior(),
  locale: const Locale('en'),
  localizationsDelegates: L.localizationsDelegates,
  supportedLocales: L.supportedLocales,
  // Matches UnifyApp: no Scaffold anywhere, so the default text style has
  // to come from here or Flutter uses its yellow-underlined error style.
  home: child,
  builder: (BuildContext context, Widget? inner) => MediaQuery(
    // `docs/architecture.md`: system text scaling to 1.3x must never clip or overlap.
    // A scaler rather than a factor: Android's own is a curve, and a test
    // that can only multiply cannot reproduce what a phone does.
    data: MediaQuery.of(context).copyWith(textScaler: scaler),
    child: DefaultTextStyle(
      style: UText.body,
      child: inner ?? const SizedBox.shrink(),
    ),
  ),
);

/// A fixed moment, so every rendered preview and widget test is deterministic.
///
/// Monday 5 October 2026 at 10:00 — the middle of Data Structures, which the
/// demo timetable runs 09:30–10:50. The demo's moved room lands on that same
/// lesson, so a running row also carries its "204 → 311" chip.
final DateTime kFixedNow = DateTime(2026, 10, 5, 10);

/// Wraps [child] in a scope signed in as the sample student, with the clock
/// stopped at [now].
///
/// The app itself has no sample data and no demo login — the portal is its only
/// source. A test still needs a believable semester, so one is generated here
/// from `sample_semester.dart` and handed to a [FakeRepository].
///
/// This builds the `ProviderScope` rather than returning a list of overrides
/// because `Override` is not exported from flutter_riverpod 3.4.3; inside the
/// constructor call the list literal's type is inferred, so it never has to be
/// named.
Widget demoScope({
  required Widget child,
  DateTime? now,
  bool signedIn = true,
  UnifyRepository? repository,
}) {
  final DateTime at = now ?? kFixedNow;

  return ProviderScope(
    // ignore: always_specify_types — Override is not exported (see above).
    overrides: [
      nowProvider.overrideWithValue(() => at),
      repositoryProvider.overrideWithValue(
        repository ?? sampleRepository(at, signedIn: signedIn),
      ),
    ],
    child: child,
  );
}

/// A repository holding one generated semester, as the portal would have sent
/// it — including the two changes the diff would have found.
FakeRepository sampleRepository(DateTime at, {bool signedIn = true}) {
  final List<DatedLesson> lessons = SampleSemester.lessons(at);
  return FakeRepository(
    student: SampleSemester.student,
    isSignedIn: signedIn,
    data: TimetableData(
      semester: SampleSemester.semester(at),
      dated: lessons,
      periods: examPeriods(lessons),
      attendance: summariseAttendance(lessons),
    ),
  );
}

/// Pumps [child] with the real providers, in a known state.
Future<void> pumpUnifyWithProviders(
  WidgetTester tester,
  Widget child, {
  DateTime? now,
  bool signedIn = true,
  UnifyRepository? repository,
  Size size = kPhone,
  double textScale = 1,
  TextScaler? textScaler,
}) async {
  await pumpUnify(
    tester,
    child,
    size: size,
    textScale: textScale,
    textScaler: textScaler,
    wrap: (Widget app) => demoScope(
      child: app,
      now: now,
      signedIn: signedIn,
      repository: repository,
    ),
  );
  // Let the session and timetable futures resolve.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
