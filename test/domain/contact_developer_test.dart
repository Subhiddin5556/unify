import 'package:flutter_test/flutter_test.dart';
import 'package:unify/features/profile/contact_developer.dart';

/// The `mailto:` the **Contact developer** row opens.
///
/// The encoding is the half of this that can be wrong without anybody
/// noticing, which is the whole reason it is a function of its own: a draft
/// with a mangled subject still opens, so nothing fails — a student just sends
/// a message titled `Unify+feedback` and nobody ever finds out why.
void main() {
  group('the mailto a tap composes', () {
    test('is addressed to the developer and nobody else', () {
      final Uri uri = contactDeveloperUri(subject: 'Unify feedback', body: '');

      expect(uri.scheme, 'mailto');
      expect(uri.path, kDeveloperEmail);
      expect(kDeveloperEmail, 'barotovotabek2008@gmail.com');
    });

    test('spells a space %20, not +', () {
      final Uri uri = contactDeveloperUri(subject: 'Unify feedback', body: '');

      // `Uri(queryParameters: …)` would have written `Unify+feedback` here —
      // form encoding, which mail clients do not agree about. The subject a
      // student sees has to be the subject that was written.
      expect(uri.toString(), contains('subject=Unify%20feedback'));
      expect(uri.toString(), isNot(contains('+')));
      expect(uri.queryParameters['subject'], 'Unify feedback');
    });

    test('keeps the line breaks in the body', () {
      final Uri uri = contactDeveloperUri(
        subject: 'Unify feedback',
        body: 'Hi,\n\n\n—\nUnify 1.2.0 (29) · iOS',
      );

      // %0A, rather than the newlines being dropped and the build line ending
      // up on the same line as the greeting.
      expect(uri.toString(), contains('%0A'));
      expect(uri.queryParameters['body'], 'Hi,\n\n\n—\nUnify 1.2.0 (29) · iOS');
    });

    test('survives the characters the body actually contains', () {
      // The real body carries an em dash, a middle dot and the brackets round
      // a build number — none of them legal in a URI unescaped.
      final Uri uri = contactDeveloperUri(
        subject: 'Unify feedback',
        body: '—  ·  (29) & ? # =',
      );

      expect(uri.queryParameters['body'], '—  ·  (29) & ? # =');
      // An unescaped `&` or `#` would end the body early and lose the rest.
      expect(uri.queryParameters.length, 2);
    });
  });
}
