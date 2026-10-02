import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models.dart';
import 'session.dart';

/// Stores the session in shared preferences.
///
/// It holds a course id, a subgroup and a flag — no personal data of any kind,
/// which is the point of readme §11's privacy rule.
class PreferencesSessionStore implements SessionStore {
  PreferencesSessionStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const String _courseKey = 'unify.course_id';
  static const String _subgroupKey = 'unify.subgroup';
  static const String _adminKey = 'unify.is_admin';
  static const String _joinedKey = 'unify.joined_at';

  @override
  Future<Session> load() async {
    final String? courseId = await _prefs.getString(_courseKey);
    final bool isAdmin = await _prefs.getBool(_adminKey) ?? false;
    if (courseId == null) {
      return Session(isAdmin: isAdmin);
    }
    final int subgroup = await _prefs.getInt(_subgroupKey) ?? Subgroup.all;
    final int? joinedMs = await _prefs.getInt(_joinedKey);
    return Session(
      membership: Membership(
        courseId: courseId,
        subgroup: subgroup,
        joinedAt: joinedMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(joinedMs),
      ),
      isAdmin: isAdmin,
    );
  }

  @override
  Future<void> save(Session session) async {
    await _prefs.setBool(_adminKey, session.isAdmin);
    final Membership? membership = session.membership;
    if (membership == null) {
      await _prefs.remove(_courseKey);
      await _prefs.remove(_subgroupKey);
      await _prefs.remove(_joinedKey);
      return;
    }
    await _prefs.setString(_courseKey, membership.courseId);
    await _prefs.setInt(_subgroupKey, membership.subgroup);
    if (membership.joinedAt != null) {
      await _prefs.setInt(
        _joinedKey,
        membership.joinedAt!.millisecondsSinceEpoch,
      );
    }
  }
}

/// Keeps the session only in memory. Used by tests and by previews.
class InMemorySessionStore implements SessionStore {
  InMemorySessionStore([this._session = Session.empty]);

  Session _session;

  @override
  Future<Session> load() async => _session;

  @override
  Future<void> save(Session session) async => _session = session;
}
