import 'package:meta/meta.dart';

/// Which store this copy of the app came from, as far as updating it goes.
///
/// Not `TargetPlatform`: nothing in `lib/domain/` imports Flutter, and the
/// only thing the domain needs to know is which of the two links to hand
/// back.
enum AppStore { android, ios, other }

/// What the portal has published about the app itself.
///
/// The university's own floor under the app, carried on the schedule reply
/// beside the timetable. Every field is optional and an empty one is the
/// normal state: until the portal publishes anything here, Unify says nothing
/// about versions at all, which is the same way `grades/` and the absence
/// limit are handled — read it the moment it appears, and never invent it.
///
/// Deliberately *not* fetched from anywhere else. The privacy policy tells
/// students that the only host Unify ever connects to is the portal, and
/// `privacy_claims_test.dart` holds the app to it — so the one server allowed
/// to say "this build is too old" is the one that already has all their data.
@immutable
final class AppRelease {
  const AppRelease({
    this.minimum,
    this.latest,
    this.message,
    this.androidUrl,
    this.iosUrl,
  });

  /// Nothing published. Every build is current.
  static const AppRelease none = AppRelease();

  /// The oldest build still allowed to run.
  ///
  /// This is the hard one, and it is the portal's to set rather than the
  /// app's: a build is only ever locked out because the registry has changed
  /// something it can no longer read, and only the registry knows when that
  /// happened. Null — which is the default and the state today — means no
  /// build is ever locked out.
  final String? minimum;

  /// The newest release there is. A build below it is offered an update, once,
  /// and can carry on either way.
  final String? latest;

  /// One line from the portal about why, shown on the blocking screen.
  ///
  /// Theirs rather than Unify's, because the reason is theirs: "the attendance
  /// register moved" is a sentence only the registry can write, and a student
  /// faced with a wall deserves better than "an update is required".
  final String? message;

  /// Where to send someone to get it. Two, because the stores are two.
  final String? androidUrl;
  final String? iosUrl;

  bool get isEmpty => minimum == null && latest == null;

  String? urlFor(AppStore store) => switch (store) {
    AppStore.android => androidUrl,
    AppStore.ios => iosUrl,
    AppStore.other => null,
  };

  @override
  bool operator ==(Object other) =>
      other is AppRelease &&
      other.minimum == minimum &&
      other.latest == latest &&
      other.message == message &&
      other.androidUrl == androidUrl &&
      other.iosUrl == iosUrl;

  @override
  int get hashCode => Object.hash(minimum, latest, message, androidUrl, iosUrl);

  @override
  String toString() => 'AppRelease(minimum: $minimum, latest: $latest)';
}

/// Where this build stands against what the portal has published.
enum UpdateStanding {
  /// Nothing to say. The overwhelming majority of launches.
  current,

  /// A newer release exists. Worth offering once; never worth insisting on.
  newer,

  /// Below the floor the portal has set. The app does not go past this.
  tooOld,
}

/// Whether this build may run, and whether there is something newer.
///
/// **It can only ever answer [UpdateStanding.tooOld] on positive evidence** —
/// a floor that was published, that parses, and that this build is genuinely
/// below. Anything it cannot read, in either version, reads as
/// [UpdateStanding.current]: locking a student out of their own timetable is
/// the most damaging thing this app is able to do to them, and it must never
/// happen because a string arrived in a shape nobody expected.
UpdateStanding standingOf({
  required AppRelease release,
  required String version,
}) {
  if (!_isReadable(version)) {
    return UpdateStanding.current;
  }
  final String? minimum = release.minimum;
  if (minimum != null &&
      _isReadable(minimum) &&
      compareAppVersions(version, minimum) < 0) {
    return UpdateStanding.tooOld;
  }
  final String? latest = release.latest;
  if (latest != null &&
      _isReadable(latest) &&
      compareAppVersions(version, latest) < 0) {
    return UpdateStanding.newer;
  }
  return UpdateStanding.current;
}

/// Compares two dotted version strings: negative when [a] is older.
///
/// Numeric, segment by segment, which is the whole point — `1.10.0` is newer
/// than `1.9.0` and a string comparison says the opposite. Missing segments
/// count as zero, so `1.2` and `1.2.0` are the same release.
///
/// Tolerant, because one side of every comparison is typed into a server
/// somewhere by hand: a build suffix (`1.2.0+30`), a pre-release tail
/// (`1.3.0-beta`) and a stray `v` are all ignored rather than being read as a
/// different version.
int compareAppVersions(String a, String b) {
  final List<int> left = _segments(a);
  final List<int> right = _segments(b);
  final int length = left.length > right.length ? left.length : right.length;
  for (int i = 0; i < length; i++) {
    final int one = i < left.length ? left[i] : 0;
    final int other = i < right.length ? right[i] : 0;
    if (one != other) {
      return one < other ? -1 : 1;
    }
  }
  return 0;
}

List<int> _segments(String version) => <int>[
  for (final String piece in _core(version).split('.'))
    int.tryParse(piece.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
];

/// `1.2.0` out of ` v1.2.0+30 ` or `1.2.0-rc.1`.
String _core(String version) =>
    version.trim().split('+').first.split('-').first;

/// Whether there is a number in there at all.
///
/// `_segments` answers zero for anything it cannot read, and zero is older
/// than every real version — so without this check an unreadable string would
/// be the oldest build there is, and a floor of any kind would lock the app.
bool _isReadable(String version) => RegExp(r'\d').hasMatch(_core(version));
