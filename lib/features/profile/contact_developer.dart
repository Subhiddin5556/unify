import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config.dart';
import '../../design/components/toast.dart';
import '../../l10n/app_localizations.dart';

/// Where a student's message goes.
///
/// One address, supplied at build time and empty by default. There is no
/// form, no server and no ticket queue — a `mailto:` hands the whole thing
/// to the phone's own mail app, which already knows the student's address,
/// already has a drafts folder, and is the one place a reply can arrive.
/// Unify sends nothing itself and keeps no copy, which is the same promise
/// `PrivacyScreen` makes about everything else.
///
/// It lives in [UnifyConfig] now, beside the flag that decides whether any of
/// this is reachable at all: the review checklist calls the two of them
/// `CONTACT_EMAIL` and `CONTACT_DEVELOPER_ENABLED`, and a flag in one file with
/// the address it gates in another is how one of them gets changed alone.
const String kDeveloperEmail = UnifyConfig.contactEmail;

/// Whether the row exists on screen. See [UnifyConfig.contactReachable].
///
/// **False, so nothing shows it.** Everything below still works; there is
/// simply nowhere to tap, and with no `CONTACT_EMAIL` in the build there is
/// nowhere for it to write to either. `NotificationSettings` is the one
/// screen that had the row, and `test/widget/contact_hidden_test.dart` is
/// what keeps a second one from appearing without the flag being read.
bool get kContactDeveloperEnabled => UnifyConfig.contactReachable;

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

/// `Unify 1.2.0` — the app's own name and version, read rather than written.
///
/// Both come from the app's configuration: the name from the ARB, which is
/// where `CFBundleDisplayName` and `android:label` are kept in step with what
/// a student reads, and the version from [UnifyConfig], which `build.sh` fills
/// in from `pubspec.yaml`. A hand-written subject is a subject that still says
/// 1.1.0 three releases later, and the version is the one thing in a bug
/// report nobody thinks to include.
///
/// Not translated and not a sentence: a subject line is read in a list, and
/// what makes it useful there is the build it came from.
@visibleForTesting
String contactSubject(L l10n) => '${l10n.appName} ${UnifyConfig.version}';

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
    subject: contactSubject(l10n),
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
