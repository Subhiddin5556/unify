import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// Pulls the timetable again, and waits for it.
///
/// This is the one path that always reaches the portal, because somebody is
/// holding the phone and asking: opening and resuming the app now sync only
/// when what is on the phone has gone stale (`SyncPolicy`), so without the
/// `force` here a pull would quietly do nothing.
///
/// The sync is asked for directly rather than by invalidating the provider,
/// so the request happens exactly once — the rebuild afterwards reads the
/// semester it just wrote.
Future<void> resync(WidgetRef ref) async {
  await ref.read(repositoryProvider).sync(force: true);
  ref.invalidate(studentContextProvider);
  await ref.read(studentContextProvider.future);
}
