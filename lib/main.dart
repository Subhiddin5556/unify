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
      child: const UnifyApp(),
    ),
  );
}
