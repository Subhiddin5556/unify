import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';

/// Where a link opens.
///
/// [inApp] is an `SFSafariViewController` on iOS and a Chrome Custom Tab on
/// Android: the page appears over Unify, with the address bar visible, and
/// closing it puts the student back exactly where they were. [external] hands
/// the URL to the phone's own browser, which is what every link in Unify did
/// before this and what the announcement links still do.
///
/// Which one is [UnifyConfig.linkOpenMode]'s decision, not the caller's — see
/// [configured]. A caller may still pass one explicitly, which is what the
/// tests do.
enum LinkOpenMode {
  inApp,
  external;

  /// What this build was told to do. `in_app` unless the build said
  /// `--dart-define=LINK_OPEN_MODE=external`.
  static LinkOpenMode get configured =>
      UnifyConfig.opensLinksInApp ? LinkOpenMode.inApp : LinkOpenMode.external;
}

/// Opens a link, and answers whether it opened.
///
/// A class with one method rather than a bare function, so a test can hand the
/// screen a different one and read back the URL that was asked for — which is
/// the only way to check that *Terms of Service* goes where it says it does
/// without a browser on the far end. [linkOpenerProvider] is where the app
/// gets its.
///
/// **No `canLaunchUrl` first**, for the reason `contactDeveloper` gives at
/// length: on iOS that answers for a scheme only when the scheme is listed in
/// `LSApplicationQueriesSchemes`, so asking returns false on a perfectly
/// ordinary iPhone. [launchUrl] is asked to do the work and its own answer is
/// what gets believed.
@immutable
class LinkOpener {
  const LinkOpener();

  Future<bool> open(Uri uri, {LinkOpenMode? mode}) async {
    final LinkOpenMode chosen = mode ?? LinkOpenMode.configured;
    if (await _launch(uri, chosen)) {
      return true;
    }
    // A phone with no Custom Tabs provider and no web view — or an iPhone
    // where the sheet refused to present — still has a browser. Falling back
    // is not second-guessing the config: `in_app` is a preference about where
    // the page appears, and a page that does not appear at all is worse than
    // one that appears in the wrong place.
    if (chosen == LinkOpenMode.inApp) {
      return _launch(uri, LinkOpenMode.external);
    }
    return false;
  }

  Future<bool> _launch(Uri uri, LinkOpenMode mode) async {
    try {
      return await launchUrl(
        uri,
        mode: switch (mode) {
          LinkOpenMode.inApp => LaunchMode.inAppBrowserView,
          LinkOpenMode.external => LaunchMode.externalApplication,
        },
      );
    } on Object {
      // A platform with no handler at all throws rather than answering false.
      return false;
    }
  }
}

final Provider<LinkOpener> linkOpenerProvider = Provider<LinkOpener>(
  (Ref ref) => const LinkOpener(),
);
