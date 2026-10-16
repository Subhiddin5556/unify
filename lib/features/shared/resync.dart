import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// Pulls the timetable again, and waits for it.
///
/// Readme §10 syncs on every launch and resume by itself, so this is for the
/// moment a student does not believe it: they have just been told a room
/// changed, and they want to see it now.
Future<void> resync(WidgetRef ref) async {
  ref.invalidate(studentContextProvider);
  await ref.read(studentContextProvider.future);
}
