import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/stories/stories_providers.dart';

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
  // Stories first, and not awaited: a story server that is slow or gone must
  // not hold up the one thing the student actually pulled for. Invalidating
  // is enough — the row rebuilds whenever the answer arrives, or never.
  ref.invalidate(storiesProvider);

  await ref.read(repositoryProvider).sync(force: true);
  ref.invalidate(studentContextProvider);
  await ref.read(studentContextProvider.future);
}
