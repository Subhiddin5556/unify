import 'package:meta/meta.dart';

/// Who is signed in.
///
/// The portal knows far more about a student than Unify has any business
/// keeping, so this is deliberately four fields: enough to put a name in
/// Settings and the group on the About row, and nothing that would make the
/// phone worth stealing. It never leaves the device.
@immutable
final class StudentProfile {
  const StudentProfile({
    required this.username,
    this.name,
    this.group,
    this.programme,
    this.year,
    this.studentId,
  });

  /// What they typed to sign in. The only field the portal is guaranteed to
  /// have given us, so it is what the cache is keyed on.
  final String username;

  final String? name;

  /// The student group — the answer to "which course am I in".
  final String? group;

  /// Faculty, speciality or programme, when the portal says.
  final String? programme;

  /// Which year of it they are in — "2", or "2nd" — exactly as sent. The
  /// portal does not currently send one; the field is here so that the day it
  /// does, nothing above the data layer changes.
  final String? year;

  final String? studentId;

  /// Their name if the portal gave one, otherwise the username — a screen
  /// should never have to decide this for itself.
  String get displayName {
    final String trimmed = (name ?? '').trim();
    return trimmed.isEmpty ? username : trimmed;
  }

  /// The one line under the name: group first, because that is what a student
  /// recognises themselves by.
  String? get affiliation {
    for (final String? value in <String?>[group, programme]) {
      final String trimmed = (value ?? '').trim();
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is StudentProfile &&
      other.username == username &&
      other.name == name &&
      other.group == group &&
      other.programme == programme &&
      other.year == year &&
      other.studentId == studentId;

  @override
  int get hashCode =>
      Object.hash(username, name, group, programme, year, studentId);

  @override
  String toString() => 'StudentProfile($username, ${group ?? 'no group'})';
}
