import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config.dart';
import '../../design/components/toast.dart';
import '../../l10n/app_localizations.dart';

/// Where a student's message goes.
///
/// One address, written once. There is no form, no server and no ticket
/// queue — a `mailto:` hands the whole thing to the phone's own mail app,
/// which already knows the student's address, already has a drafts folder, and
/// is the one place a reply can arrive. Unify sends nothing itself and keeps no
/// copy, which is the same promise `PrivacyScreen` makes about everything else.
const String kDeveloperEmail = 'barotovotabek2008@gmail.com';

/// The `mailto:` a tap on **Contact developer** opens.
///
/// Built by hand rather than through `Uri(queryParameters: …)`, which encodes
/// in `application/x-www-form-urlencoded` — where a space becomes `+`. Mail
/// clients do not agree about what a `+` in a `mailto` subject means, and the
/// ones that read it literally open a draft titled `Unify+feedback`.
/// [Uri.encodeComponent] gives `%20`, which all of them read the same way, and
/// `%0A` for the newlines in [body] rather than dropping the line breaks.
///
/// Separate from the launching below, and `@visibleForTesting`, because the
/// encoding is the half that can be wrong without anybody noticing: a draft
/// that opens with a mangled subject still opens.
@visibleForTesting
Uri contactDeveloperUri({required String subject, required String body}) =>
    Uri.parse(
      'mailto:$kDeveloperEmail'
      '?subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(body)}',
    );

/// `iOS`, `Android` — the platform's own name, which is not translated.
///
/// It goes in the body so a report says which half of the app it is about.
/// Several things in Unify are platform-specific in ways a student cannot see
/// and would not think to mention: the widgets are written twice, the
/// notification permission is asked for differently, and the background task
/// is a promise on one platform and a hint on the other.
String _platformName() => switch (defaultTargetPlatform) {
  TargetPlatform.iOS => 'iOS',
  TargetPlatform.android => 'Android',
  final TargetPlatform other => other.name,
};

/// Opens the mail app with a message to the developer already addressed.
///
/// **No `canLaunchUrl` first.** On iOS that answers for a scheme only when the
/// scheme is listed in `LSApplicationQueriesSchemes`, and `mailto` is not —
/// so asking returns false on a perfectly ordinary iPhone and the row would
/// refuse to do anything. [launchUrl] is asked to do the work and its own
/// answer is what gets believed.
///
/// A phone with no mail account set up has nothing to open, and then the only
/// useful thing left is the address itself: it goes on the clipboard and the
/// toast says so, rather than the tap doing nothing at all.
Future<void> contactDeveloper(BuildContext context) async {
  final L l10n = L.of(context);
  final Uri uri = contactDeveloperUri(
    subject: l10n.contactSubject,
    body: l10n.contactBody(UnifyConfig.versionLabel, _platformName()),
  );

  bool opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    // A platform with no handler at all throws rather than answering false.
    opened = false;
  }
  if (opened || !context.mounted) {
    return;
  }

  await Clipboard.setData(const ClipboardData(text: kDeveloperEmail));
  if (context.mounted) {
    showUToast(context, l10n.contactNoMailApp);
  }
}
