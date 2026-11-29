import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The privacy policy, checked against the app it describes.
///
/// `PrivacyScreen` makes four flat claims to Google Play and to the student:
/// the only host Unify talks to is the university's portal, there is no
/// analytics or advertising or crash reporting in it, nothing is shared with a
/// third party, and none of it survives a sign-out or rides along in a backup.
///
/// A policy is only worth the code behind it, and the usual way one goes stale
/// is a dependency somebody added for a good reason in a hurry. So the claims
/// are tested rather than trusted: **whatever fails here is a sentence in
/// `lib/l10n/app_en.arb` that is no longer true, and the fix is to change the
/// policy as well as the code.**
///
/// This is also where Google Play's restricted permissions are pinned. The
/// manifest is the one file in the project where a single line can get an
/// upload rejected, and the rejection arrives days later, from a reviewer, in
/// an email.
void main() {
  late String pubspecDependencies;

  setUpAll(() {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    // Only what ships. A test harness is not in the app a student installs.
    pubspecDependencies = pubspec.substring(
      pubspec.indexOf('\ndependencies:'),
      pubspec.indexOf('\ndev_dependencies:'),
    );
  });

  group('"no third-party service of any kind"', () {
    test('and so nothing that reports, measures or advertises', () {
      // Each of these would have to be declared on the Data safety form, and
      // most of them collect an advertising ID the moment they are linked.
      const List<String> trackers = <String>[
        'firebase',
        'google_mobile_ads',
        'google_analytics',
        'crashlytics',
        'sentry',
        'mixpanel',
        'amplitude',
        'segment',
        'appsflyer',
        'adjust',
        'onesignal',
        'facebook_',
        'posthog',
        'datadog',
        'bugsnag',
      ];
      for (final String name in trackers) {
        expect(
          pubspecDependencies.contains(name),
          isFalse,
          reason:
              '$name ships in the app, so "there is no analytics, no '
              'advertising and no crash reporting in this app" is no longer '
              'true. Update the policy, and the Data safety form with it.',
        );
      }
    });

    test('and the only hosts in the app are the portal and the policy page', () {
      // **Two, and the second one cost a paragraph.**
      //
      // `portal.dii.tj` is the only host Unify itself connects to: the policy
      // says so, the Data safety form says so, and that is still true.
      //
      // The other is the page behind **Terms of Service** and **Privacy
      // Policy** under the Sign in button — `UnifyConfig.legalUrl`. Nothing in
      // the app fetches it. It is opened, on a tap, by the system's own
      // browser (`SFSafariViewController` or a Chrome Custom Tab), with
      // nothing of the student's attached, and it is a document rather than a
      // service. `privacySendsBody` now says that in as many words, which is
      // the condition this exemption comes with.
      //
      // The rule the test exists for has not moved: **a host added to make a
      // feature easier still fails here.** The version manifest behind the
      // update gate is the standing example — it waits on a field in the
      // portal's own reply rather than on a file hosted anywhere else. Adding
      // to this set means writing the paragraph above for the new one, and
      // changing the policy in the same commit.
      final RegExp host = RegExp(r'https?://([A-Za-z0-9.-]+\.[A-Za-z]{2,})');
      final Set<String> hosts = <String>{};
      for (final FileSystemEntity file in Directory(
        'lib',
      ).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) {
          continue;
        }
        for (final RegExpMatch match in host.allMatches(
          file.readAsStringSync(),
        )) {
          hosts.add(match.group(1)!);
        }
      }

      expect(
        hosts,
        <String>{'portal.dii.tj', 'invalidregistereduser.github.io'},
        reason:
            'the policy tells the student the only connection Unify makes is '
            'to portal.dii.tj, and that the one other address in the app is '
            'the policy page itself. Anything else here is a sentence to '
            'rewrite.',
      );
    });
  });

  group("Apple's half of the same promise", () {
    /// Apple requires a privacy manifest of every app that uses a
    /// required-reason API, and rejects an upload that uses one without
    /// declaring it. The rejection arrives as an email days later, from a
    /// reviewer — which is the same shape of failure the Play permissions
    /// below are pinned against, and deserves the same treatment.
    ///
    /// An app extension is its own bundle, so the widget needs its own.
    for (final String path in <String>[
      'ios/Runner/PrivacyInfo.xcprivacy',
      'ios/UnifyWidget/PrivacyInfo.xcprivacy',
    ]) {
      test('$path exists and declares what it uses', () {
        final File file = File(path);
        expect(file.existsSync(), isTrue, reason: '$path is missing');

        final String manifest = file.readAsStringSync();

        // No tracking, nothing collected. Both of these are claims the policy
        // screen already makes to the student.
        expect(manifest, contains('<key>NSPrivacyTracking</key>'));
        expect(manifest, contains('<false/>'));
        expect(manifest, contains('<key>NSPrivacyCollectedDataTypes</key>'));

        // `NSUserDefaults` is the one required-reason API in the app, and it
        // is reached twice: `shared_preferences` for the reminder settings
        // (1C8F.1), and the App Group the widget reads the week out of
        // (CA92.1). The extension only does the second.
        expect(
          manifest,
          contains('NSPrivacyAccessedAPICategoryUserDefaults'),
          reason:
              'the app reads NSUserDefaults through shared_preferences and '
              'through the widget App Group, and Apple asks why',
        );
        expect(manifest, contains('CA92.1'));
      });
    }

    test('and both are in the build, not just in the folder', () {
      // A manifest Xcode does not copy is a manifest that is not in the
      // bundle, and nothing says so until the upload is rejected. Both have
      // to be in their target's Resources phase.
      final String project = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();

      expect(
        RegExp(
          r'PrivacyInfo\.xcprivacy in Resources \*/ = \{isa = PBXBuildFile',
        ).allMatches(project).length,
        2,
        reason: 'one PBXBuildFile each for Runner and UnifyWidgetExtension',
      );
      expect(
        RegExp(r'/\* PrivacyInfo\.xcprivacy in Resources \*/,')
            .allMatches(project)
            .length,
        2,
        reason: 'each has to be listed in its own target\'s Resources phase',
      );
    });
  });

  group('the Android manifest', () {
    late String manifest;

    setUpAll(() {
      manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
    });

    test('asks for nothing Google Play restricts', () {
      // Each of these needs a declaration form, a demo video, or a permitted
      // use case Unify does not have — and none of them is anything a
      // timetable does. `USE_EXACT_ALARM` is the one restricted permission
      // the app does declare, deliberately: the manifest says why, in as
      // many words as a reviewer who asks will want.
      const List<String> restricted = <String>[
        'QUERY_ALL_PACKAGES',
        'REQUEST_INSTALL_PACKAGES',
        'MANAGE_EXTERNAL_STORAGE',
        'REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
        'ACCESS_FINE_LOCATION',
        'ACCESS_COARSE_LOCATION',
        'ACCESS_BACKGROUND_LOCATION',
        'READ_SMS',
        'RECEIVE_SMS',
        'READ_CALL_LOG',
        'READ_CONTACTS',
        'READ_MEDIA_IMAGES',
        'CAMERA',
        'RECORD_AUDIO',
        'PACKAGE_USAGE_STATS',
        'BIND_ACCESSIBILITY_SERVICE',
        'BIND_NOTIFICATION_LISTENER_SERVICE',
        'AD_ID',
      ];
      for (final String permission in restricted) {
        expect(
          manifest.contains(permission),
          isFalse,
          reason:
              '$permission is restricted by Google Play. Whatever needs it '
              'needs a declaration in Play Console first, and the privacy '
              'policy and Data safety form change with it.',
        );
      }
    });

    test('keeps the student out of Android backup', () {
      // The policy says none of it is in a cloud backup or a phone-to-phone
      // transfer. Both of those are this one attribute and the rules file
      // beside it.
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:dataExtractionRules='));
    });

    test('and sends nothing in the clear', () {
      expect(
        manifest.contains('usesCleartextTraffic="true"'),
        isFalse,
        reason: 'the policy says HTTPS, and a password is being sent',
      );
    });
  });

  group('nothing personal is written into the source', () {
    test('no email address anywhere the app ships from', () {
      // A personal address sat in `lib/app/config.dart` for months, for a
      // feature that is switched off — so it was never in anybody's app and
      // was in a public repository the whole time. Addresses belong in the
      // build (`CONTACT_EMAIL`), not in the tree.
      final RegExp email = RegExp(
        r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
      );
      final List<String> offenders = <String>[];

      for (final FileSystemEntity entity in Directory(
        'lib',
      ).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        for (final RegExpMatch found in email.allMatches(
          entity.readAsStringSync(),
        )) {
          final String address = found.group(0)!;
          // `@2x.png`-style asset names and the like are not addresses.
          if (address.contains('example') || address.startsWith('@')) {
            continue;
          }
          offenders.add('${entity.path}: $address');
        }
      }

      expect(
        offenders,
        isEmpty,
        reason: 'an address in the source is an address in a public repository',
      );
    });
  });

  group('"none of it survives a sign-out"', () {
    late String repository;

    setUpAll(() {
      repository = File('lib/data/portal/portal_repository.dart')
          .readAsStringSync();
    });

    test('every store the repository holds is emptied', () {
      // The claim above was in this file's own description for months while
      // being false: the mark book — their courses, their teachers, their
      // scores — was cached and never cleared, so it sat in preferences
      // after a sign-out for whoever was handed the phone next.
      //
      // Written against the source rather than against behaviour on purpose.
      // The behaviour has its own test; this is the one that fails when
      // somebody adds the *next* cache, which is how the first one got in.
      final RegExp fields = RegExp(
        r'^\s+final (\w*(?:Cache|Store))\b\s+(_\w+);',
        multiLine: true,
      );
      final Iterable<RegExpMatch> held = fields.allMatches(repository);
      expect(
        held,
        isNotEmpty,
        reason: 'the field declarations moved; this test needs rewriting',
      );

      final int start = repository.indexOf('Future<void> signOut() async {');
      expect(start, isNot(-1));
      // To the end of that method and no further, so a `clear` belonging to
      // the next one cannot pass this by accident.
      final int end = repository.indexOf('\n  }', start);
      expect(end, greaterThan(start));
      final String body = repository.substring(start, end);

      for (final RegExpMatch field in held) {
        final String name = field.group(2)!;
        // `_releases` is the portal's word about the app itself — a version
        // floor, nothing of the student's — and is deliberately kept.
        if (name == '_releases') {
          continue;
        }
        expect(
          body.contains('$name.clear('),
          isTrue,
          reason:
              '$name (${field.group(1)}) is not cleared when a student signs '
              'out. Either clear it there, or say in the privacy policy that '
              'it is kept.',
        );
      }
    });
  });
}
