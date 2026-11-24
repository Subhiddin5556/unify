import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which stories this phone has already watched.
///
/// Only ever used to choose a ring colour, so it is kept in shared
/// preferences rather than the keystore and nothing is lost if it goes: the
/// worst a wiped list does is colour a ring amber twice.
///
/// Ids of stories that have since expired are dropped on every write, so this
/// cannot grow without bound on a phone that is never reinstalled.
class SeenStories extends AsyncNotifier<Set<String>> {
  static const String _key = 'unify.stories.seen';

  SharedPreferencesAsync get _prefs => SharedPreferencesAsync();

  @override
  Future<Set<String>> build() async {
    try {
      return (await _prefs.getStringList(_key) ?? const <String>[]).toSet();
    } on Object {
      return <String>{};
    }
  }

  Future<void> markSeen(
    String id, {
    required Iterable<String> stillLive,
  }) async {
    final Set<String> current = <String>{
      ...(state.value ?? const <String>{}),
      id,
    };
    // Keep only what could still be shown; the rest can never be asked about.
    final Set<String> trimmed = current.intersection(stillLive.toSet());
    state = AsyncData<Set<String>>(trimmed);
    try {
      await _prefs.setStringList(_key, trimmed.toList());
    } on Object {
      // A preference that will not write costs a ring colour, nothing more.
    }
  }
}

final AsyncNotifierProvider<SeenStories, Set<String>> seenStoriesProvider =
    AsyncNotifierProvider<SeenStories, Set<String>>(SeenStories.new);
