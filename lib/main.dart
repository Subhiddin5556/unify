import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers.dart';

Future<void> main() async {
  final UnifyServices services = await bootstrap();

  runApp(
    ProviderScope(
      // ignore: always_specify_types — Override is not exported by flutter_riverpod.
      overrides: [servicesProvider.overrideWithValue(services)],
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
