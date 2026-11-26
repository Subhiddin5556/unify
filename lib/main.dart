import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers.dart';

Future<void> main() async {
  _catchEverything();

  final UnifyServices services = await bootstrap();

  runApp(
    ProviderScope(
      // ignore: always_specify_types — Override is not exported by flutter_riverpod.
      overrides: [
        servicesProvider.overrideWithValue(services),
        signedInAtLaunchProvider.overrideWithValue(services.signedInAtLaunch),
      ],
      // Riverpod 3 retries any provider that throws — ten times, backing off
      // from 200ms to 6.4s — which showed up in a portal log as a burst of
      // identical requests from one tap. That is the wrong instinct for this
      // app: a call that failed has a cached semester behind it and a quiet
      // "Offline · updated 2 h ago" to say so, and a student pulls to refresh
      // when they want it tried again. Nothing retries unless this file says
      // so.
      retry: (int attempt, Object error) => null,
      child: const UnifyApp(),
    ),
  );
}

/// The last line: anything that escapes a build, a callback or a stray Future.
///
/// There is no crash reporter and there will not be one — nothing about a
/// student leaves the phone — so there is nowhere for these to go. In a debug
/// build they print exactly as they always did. In a release build they are
/// swallowed: a Dart stack trace is not something a student can act on, the
/// screen behind it usually still works, and whatever failed will be tried
/// again on the next sync.
void _catchEverything() {
  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  // Errors from outside the Flutter framework — a platform channel, or a Future
  // nobody awaited. Returning true says this one is handled, which stops the
  // engine printing it a second time.
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    if (kDebugMode) {
      FlutterError.presentError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
    }
    return true;
  };
}
