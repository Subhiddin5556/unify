import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../domain/models/story.dart';
import '../portal/portal_credentials.dart';
import '../session.dart';
import 'stories_client.dart';

/// One client for the whole app, so one session is fetched rather than one
/// per screen. Closed with the provider, which matters on sign-out.
final Provider<StoriesClient> storiesClientProvider = Provider<StoriesClient>((
  Ref ref,
) {
  final StoriesClient client = StoriesClient();
  ref.onDispose(client.forgetSession);
  return client;
});

/// The live stories, or [Stories.unavailable].
///
/// **This provider cannot fail.** Not "is unlikely to" — the client swallows
/// every error there is and answers `unavailable`, so the only states this
/// ever has are loading and data. A `.when(error: …)` on it would be dead
/// code, and the Today screen is written knowing that.
///
/// It is also not watched by anything the timetable needs. Today reads it for
/// one widget at the top of the list; if it never resolves, the rest of the
/// screen has already painted.
final FutureProvider<Stories> storiesProvider = FutureProvider<Stories>((
  Ref ref,
) async {
  if (!UnifyConfig.storiesEnabled) {
    return _nothing(
      'no STORIES_BASE_URL in this build — run with '
      '--dart-define=STORIES_BASE_URL=http://10.0.2.2:8080',
    );
  }

  final Session session = await ref.watch(sessionProvider.future);
  if (!session.isSignedIn) return _nothing('not signed in');

  final PortalSession? portal = await ref
      .watch(servicesProvider)
      .credentials
      .read();
  if (portal == null) return _nothing('no portal session in the keystore');

  final Stories stories = await ref
      .watch(storiesClientProvider)
      .fetch(
        studentCode: portal.student.username,
        portalToken: portal.token,
        now: ref.watch(nowProvider)(),
      );
  if (!stories.available) {
    return _nothing('the stories server did not answer — is it running?');
  }

  // The composer also appears for a hardcoded superadmin, so the person who
  // needs to post can always find the button even if the server has just
  // restarted and has not said who they are yet. The server still decides
  // whether the publish goes through; see `UnifyConfig.superadminCodes`.
  final bool localSuperadmin = UnifyConfig.isSuperadminCode(
    portal.student.username,
  );
  final Stories answer = stories.canPublish || !localSuperadmin
      ? stories
      : stories.asPublisher();
  if (kDebugMode) {
    debugPrint(
      '[stories] ${answer.items.length} live, '
      'canPublish=${answer.canPublish}'
      '${answer.canPublish && !stories.canPublish ? ' (local superadmin)' : ''}',
    );
  }
  return answer;
});

/// No row, and — in a debug build — a line saying why.
///
/// Every one of these is the same thing to a student, which is the whole
/// design. It is not the same thing to whoever is wondering why the row is
/// not there, and "nothing happened" is the worst possible answer to that.
Stories _nothing(String because) {
  if (kDebugMode) {
    debugPrint('[stories] no row: $because');
  }
  return Stories.unavailable;
}
