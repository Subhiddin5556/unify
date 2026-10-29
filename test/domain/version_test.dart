import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/config.dart';

/// The version, checked against the file that ships it.
///
/// `pubspec.yaml` holds the real one — it is what Android's `versionCode` and
/// iOS's `CFBundleVersion` are read from — and `UnifyConfig.pubspecVersion`
/// has to say it again, by hand, because a `const` cannot read a file. Two
/// copies of one fact drift, and this one drifts silently: the app would go on
/// saying v1.2.0 in Settings and in its `User-Agent` for releases 1.3 and 1.4,
/// and nothing would fail.
///
/// `build.sh` passes the version in, so a build it makes is right either way.
/// This is for the builds it doesn't make — an Xcode Run, a cloud builder —
/// and it costs a millisecond.
void main() {
  late String declared;

  setUpAll(() {
    final File pubspec = File('pubspec.yaml');
    expect(pubspec.existsSync(), isTrue, reason: 'pubspec.yaml is missing');

    final RegExp line = RegExp(r'^version:\s*(\S+)\s*$', multiLine: true);
    final RegExpMatch? match = line.firstMatch(pubspec.readAsStringSync());
    expect(
      match,
      isNotNull,
      reason: "pubspec.yaml has no 'version: 1.2.0+5' line",
    );
    declared = match!.group(1)!;
  });

  test('pubspec.yaml carries a version and a build number', () {
    // `build.sh` adds one to the build number on every build, which only
    // works if there is one there to add to: `1.2.0` on its own silently
    // becomes versionCode 1 on Android, and then stays there.
    expect(
      declared,
      contains('+'),
      reason: "pubspec.yaml says 'version: $declared' with no +buildNumber",
    );
    expect(
      int.tryParse(declared.split('+').last),
      isNotNull,
      reason: "the build number in '$declared' is not a whole number",
    );
  });

  test('UnifyConfig.pubspecVersion is what pubspec.yaml says', () {
    expect(
      UnifyConfig.pubspecVersion,
      declared.split('+').first,
      reason:
          'pubspec.yaml and lib/app/config.dart disagree about the version. '
          'Change pubspecVersion in config.dart to match.',
    );
  });
}
