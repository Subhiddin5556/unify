import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The translations file, checked as a file.
///
/// `lib/l10n/app_en.arb` is hand-edited, and a malformed one does not fail a
/// build: `flutter gen-l10n` prints an error, exits, and leaves the committed
/// `app_localizations*.dart` behind — so the analyser is happy, every test
/// passes, and the breakage surfaces the next time somebody runs `./build.sh`
/// and gets "Unexpected character (at line 797)". That is exactly how it
/// happened: a string removed by hand took one brace too few with it.
///
/// Twenty milliseconds here is cheaper than finding out from a build.
void main() {
  late Map<String, Object?> arb;

  setUpAll(() {
    final File file = File('lib/l10n/app_en.arb');
    expect(file.existsSync(), isTrue, reason: '${file.path} is missing');

    try {
      arb = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    } on FormatException catch (e) {
      fail('lib/l10n/app_en.arb is not valid JSON: $e');
    }
  });

  test('every string has its metadata, and every metadata its string', () {
    final Set<String> strings = <String>{
      for (final String key in arb.keys)
        if (!key.startsWith('@')) key,
    };
    final Set<String> described = <String>{
      for (final String key in arb.keys)
        if (key.startsWith('@') && key != '@@locale') key.substring(1),
    };

    expect(
      described.difference(strings),
      isEmpty,
      reason: 'metadata left behind by a string somebody removed',
    );
    expect(
      strings.difference(described),
      isEmpty,
      reason: 'a string with no description: gen-l10n warns, reviewers guess',
    );
  });

  test('every placeholder a string uses is declared', () {
    final RegExp braces = RegExp(r'\{(\w+)[,}]');

    for (final MapEntry<String, Object?> entry in arb.entries) {
      final String key = entry.key;
      if (key.startsWith('@') || entry.value is! String) {
        continue;
      }
      final Set<String> used = braces
          .allMatches(entry.value! as String)
          .map((RegExpMatch m) => m.group(1)!)
          .toSet();
      if (used.isEmpty) {
        continue;
      }

      final Object? meta = arb['@$key'];
      final Object? declared = meta is Map<String, Object?>
          ? meta['placeholders']
          : null;
      expect(
        declared,
        isA<Map<String, Object?>>(),
        reason: '$key uses $used but declares no placeholders',
      );
      expect(
        used.difference((declared! as Map<String, Object?>).keys.toSet()),
        isEmpty,
        reason: '$key uses a placeholder it does not declare',
      );
    }
  });

  test('no string is empty, and none has a stray newline', () {
    // The rule is about **labels**: a heading that wraps onto two lines wraps
    // because of the width it was given, which is the layout's decision and
    // not something a translator should be making in a string.
    //
    // These are not labels. They are the body of a message the app composes
    // and hands to another app, where the line breaks are the content: they
    // are what leaves a student room to type above the build footer, and what
    // keeps the footer off the end of their first sentence. Nothing lays this
    // out — `mailto:` carries it verbatim, `%0A` and all — so there is no
    // layout to defer to. `contactDeveloperUri` is tested on exactly this.
    const Set<String> composedMessages = <String>{'contactBody'};

    for (final MapEntry<String, Object?> entry in arb.entries) {
      if (entry.key.startsWith('@') || entry.value is! String) {
        continue;
      }
      final String value = entry.value! as String;
      expect(value.trim(), isNotEmpty, reason: '${entry.key} is empty');
      if (composedMessages.contains(entry.key)) {
        continue;
      }
      expect(
        value,
        isNot(contains('\n')),
        reason:
            '${entry.key} spans lines; a label that wraps is the layout\'s '
            'job, not the string\'s',
      );
    }
  });
}
