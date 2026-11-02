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

    test('and the only host in the app is the university portal', () {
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
        <String>{'portal.dii.tj'},
        reason:
            'the policy tells the student the only connection Unify makes is '
            'to portal.dii.tj. Anything else here is a sentence to rewrite.',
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
      // the app does declare, deliberately: see the manifest, and
      // `docs/development.md` for what to tell a reviewer who asks.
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
}
