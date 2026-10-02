import 'package:meta/meta.dart';

import '../domain/models.dart';

/// What this device is: which course it joined, which subgroup, and whether
/// admin mode is unlocked.
///
/// There are no accounts and no passwords. This is the whole of a user's
/// identity, and it never leaves the device except as an anonymous membership
/// row.
@immutable
final class Session {
  const Session({this.membership, this.isAdmin = false});

  static const Session empty = Session();

  final Membership? membership;

  /// Admin mode stays on until "Exit admin mode".
  final bool isAdmin;

  bool get hasJoined => membership != null;
  String? get courseId => membership?.courseId;
  int get subgroup => membership?.subgroup ?? Subgroup.all;

  Session copyWith({
    Membership? membership,
    bool? isAdmin,
    bool clearMembership = false,
  }) => Session(
    membership: clearMembership ? null : (membership ?? this.membership),
    isAdmin: isAdmin ?? this.isAdmin,
  );

  @override
  bool operator ==(Object other) =>
      other is Session &&
      other.membership == membership &&
      other.isAdmin == isAdmin;

  @override
  int get hashCode => Object.hash(membership, isAdmin);

  @override
  String toString() => 'Session($membership, admin: $isAdmin)';
}

/// Where the session is kept between launches.
abstract interface class SessionStore {
  Future<Session> load();
  Future<void> save(Session session);
}
