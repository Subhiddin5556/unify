import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../app/links.dart';
import '../../design/components/toast.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../l10n/app_localizations.dart';

/// The two tappable halves of the line under the Sign in button.
///
/// Both go to the same page for now — there is one document, and a *Terms*
/// link that 404s is worse than one that lands on the policy — but they are
/// two cases rather than one so that the day there are two pages is a change
/// to [target] and to nothing else.
enum ConsentLink {
  terms,
  privacy;

  /// The page this half opens.
  Uri get target => Uri.parse(switch (this) {
    ConsentLink.terms => UnifyConfig.termsUrl,
    ConsentLink.privacy => UnifyConfig.legalUrl,
  });

  /// The words a student reads and taps. From the ARB, so a translation moves
  /// them and [patternFor] still finds them.
  String label(L l10n) => switch (this) {
    ConsentLink.terms => l10n.signInTermsLink,
    ConsentLink.privacy => l10n.signInPrivacyLink,
  };

  /// Which link the tapped words were, or null for text that is not a link.
  ///
  /// The sentence is one string with two labels inside it — that is what makes
  /// it translatable — so the tap arrives as the matched text and has to be
  /// turned back into a decision here.
  static ConsentLink? forLabel(String matched, L l10n) {
    for (final ConsentLink link in ConsentLink.values) {
      if (link.label(l10n) == matched) {
        return link;
      }
    }
    return null;
  }

  /// What counts as a link inside [L.signInConsent]: either label, exactly.
  ///
  /// Escaped, because a label is words from a translation file and nothing
  /// stops one containing a bracket. Longest first, so a label that contains
  /// the other — "Privacy" inside "Privacy Policy", in some future
  /// wording — cannot match the short one and leave the rest as plain text.
  static RegExp patternFor(L l10n) {
    final List<String> labels = <String>[
      for (final ConsentLink link in ConsentLink.values) link.label(l10n),
    ]..sort((String a, String b) => b.length.compareTo(a.length));
    return RegExp(labels.map(RegExp.escape).join('|'));
  }
}

/// "By continuing, you agree to our Terms of Service and Privacy Policy."
///
/// **No checkbox, pre-ticked or otherwise.** Tapping Sign in is the agreement,
/// which is what this sentence says and the only reason it is allowed to be
/// one line of footnote rather than a gate. A tick box here would be a second
/// thing to do before the one thing this screen is for, and a pre-ticked one
/// would be consent nobody gave.
///
/// The two labels are drawn in [UColor.next] and underlined. Blue rather than
/// the app's amber accent: amber means *now* and marks the thing to do on a
/// screen, and the thing to do here is Sign in, directly above. Blue is
/// already this screen's word for information — the notice that the portal is
/// not answering is drawn in it — and a link to a document is information.
/// Underlined because colour alone is not a signal to someone who cannot see
/// it, the same rule `ULinkedText` follows for a link in an announcement.
///
/// Stateful for one reason: a [TapGestureRecognizer] has to be disposed, and
/// this screen rebuilds on every keystroke. Two recognisers per rebuild, never
/// released, is a leak on the one screen in the app that rebuilds most.
class SignInConsent extends ConsumerStatefulWidget {
  const SignInConsent({super.key});

  @override
  ConsumerState<SignInConsent> createState() => _SignInConsentState();
}

class _SignInConsentState extends ConsumerState<SignInConsent> {
  /// One per link, made once. The words they sit under are read at tap time,
  /// so a locale change needs no new recogniser.
  late final Map<ConsentLink, TapGestureRecognizer> _taps =
      <ConsentLink, TapGestureRecognizer>{
        for (final ConsentLink link in ConsentLink.values)
          link: TapGestureRecognizer()..onTap = () => _open(link),
      };

  @override
  void dispose() {
    for (final TapGestureRecognizer tap in _taps.values) {
      tap.dispose();
    }
    super.dispose();
  }

  Future<void> _open(ConsentLink link) async {
    final L l10n = L.of(context);
    final bool opened = await ref.read(linkOpenerProvider).open(link.target);
    if (!opened && mounted) {
      showUToast(context, l10n.signInLegalFailed, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l10n = L.of(context);
    final TextStyle base = UText.footnote.copyWith(color: UColor.textSecondary);
    final TextStyle linkStyle = base.copyWith(
      color: UColor.next,
      decoration: TextDecoration.underline,
      decorationColor: UColor.next,
    );

    final String sentence = l10n.signInConsent(
      ConsentLink.terms.label(l10n),
      ConsentLink.privacy.label(l10n),
    );
    final List<InlineSpan> spans = <InlineSpan>[];
    int at = 0;

    for (final RegExpMatch match in ConsentLink.patternFor(
      l10n,
    ).allMatches(sentence)) {
      final ConsentLink? link = ConsentLink.forLabel(match.group(0)!, l10n);
      if (link == null) {
        continue;
      }
      if (match.start > at) {
        spans.add(TextSpan(text: sentence.substring(at, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: linkStyle,
          recognizer: _taps[link],
        ),
      );
      at = match.end;
    }
    if (at < sentence.length) {
      spans.add(TextSpan(text: sentence.substring(at)));
    }

    return Text.rich(
      TextSpan(style: base, children: spans),
      textAlign: TextAlign.center,
    );
  }
}
