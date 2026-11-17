import 'package:flutter_test/flutter_test.dart';
import 'package:unify/domain/app_update.dart';

/// The one thing in Unify that can lock a student out of their own timetable.
///
/// So the tests are written from the other side: most of them are about what
/// does **not** block. A floor the portal publishes is the only thing allowed
/// to, and only when it parses and only when this build is genuinely below it.
void main() {
  group('comparing versions', () {
    test('counts, rather than comparing strings', () {
      // The bug this exists to prevent: '1.10.0' sorts before '1.9.0' as text,
      // so a string comparison locks out the newest build there is.
      expect(compareAppVersions('1.10.0', '1.9.0'), greaterThan(0));
      expect(compareAppVersions('1.9.0', '1.10.0'), lessThan(0));
      expect(compareAppVersions('2.0.0', '1.99.99'), greaterThan(0));
    });

    test('a missing segment is a zero', () {
      expect(compareAppVersions('1.2', '1.2.0'), 0);
      expect(compareAppVersions('1.2.0.0', '1.2'), 0);
      expect(compareAppVersions('1.2.1', '1.2'), greaterThan(0));
    });

    test('a build number and a pre-release tail are not the version', () {
      // `pubspec.yaml` carries `1.2.0+30`, and `UnifyConfig.version` is the
      // part before the plus — but a portal typing the whole thing in must
      // not read as a different release.
      expect(compareAppVersions('1.2.0+30', '1.2.0'), 0);
      expect(compareAppVersions('1.3.0-beta', '1.3.0'), 0);
      expect(compareAppVersions('v1.4.0', '1.4.0'), 0);
      expect(compareAppVersions(' 1.4.0 ', '1.4.0'), 0);
    });
  });

  group('nothing published', () {
    test('is every build being current', () {
      // Where things stand today, on every phone: the portal sends no block
      // at all, and the app has nothing to say about versions.
      for (final String version in <String>['0.1.0', '1.2.0', '9.9.9']) {
        expect(
          standingOf(release: AppRelease.none, version: version),
          UpdateStanding.current,
        );
      }
      expect(AppRelease.none.isEmpty, isTrue);
    });
  });

  group('a floor', () {
    const AppRelease floor = AppRelease(minimum: '1.3.0', latest: '1.4.0');

    test('locks out the build below it', () {
      expect(
        standingOf(release: floor, version: '1.2.0'),
        UpdateStanding.tooOld,
      );
    });

    test('and lets the build that is exactly on it through', () {
      // At the floor, not below it. Off-by-one here is a whole release of
      // students locked out of an app that works.
      expect(
        standingOf(release: floor, version: '1.3.0'),
        UpdateStanding.newer,
      );
    });

    test('and only offers an update to anything above it', () {
      expect(
        standingOf(release: floor, version: '1.4.0'),
        UpdateStanding.current,
      );
      expect(
        standingOf(release: floor, version: '1.5.0'),
        UpdateStanding.current,
        reason: 'a build newer than the portal knows about is not out of date',
      );
    });

    test('that was lifted lets everybody back in', () {
      // The portal dropping the field is how a floor is lifted, which is why
      // `AppReleaseStore` writes an empty block over a known one instead of
      // keeping the better-known answer the way the absence limit does.
      expect(
        standingOf(release: AppRelease.none, version: '1.2.0'),
        UpdateStanding.current,
      );
    });
  });

  group('and never blocks on', () {
    test('a floor it cannot read', () {
      for (final String minimum in <String>['', 'soon', 'latest', '  ']) {
        expect(
          standingOf(
            release: AppRelease(minimum: minimum),
            version: '1.2.0',
          ),
          UpdateStanding.current,
          reason: 'a floor of "$minimum" is not evidence of anything',
        );
      }
    });

    test('a version of its own it cannot read', () {
      // `UnifyConfig.version` comes from a `--dart-define` and falls back to a
      // constant, so it is never empty in a build that exists. If it ever
      // were, an unreadable version would otherwise count as zero — older
      // than every floor — and the app would brick itself.
      for (final String version in <String>['', 'dev', '  ']) {
        expect(
          standingOf(
            release: const AppRelease(minimum: '1.3.0'),
            version: version,
          ),
          UpdateStanding.current,
        );
      }
    });

    test('a latest with no floor beside it, however far ahead', () {
      expect(
        standingOf(
          release: const AppRelease(latest: '9.0.0'),
          version: '1.2.0',
        ),
        UpdateStanding.newer,
        reason: 'newer is an offer; only a minimum is ever a wall',
      );
    });
  });

  test('a link is handed back per store, and only where there is one', () {
    const AppRelease release = AppRelease(
      minimum: '1.3.0',
      androidUrl: 'play',
      iosUrl: 'app-store',
    );
    expect(release.urlFor(AppStore.android), 'play');
    expect(release.urlFor(AppStore.ios), 'app-store');
    expect(release.urlFor(AppStore.other), isNull);
    expect(AppRelease.none.urlFor(AppStore.android), isNull);
  });
}
