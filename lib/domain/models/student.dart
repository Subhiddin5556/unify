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
    this.specialityCode,
    this.isActive,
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

  /// The speciality's own code — `310304-BENF` on the portal's web profile.
  /// Shown beside [programme], in tabular figures, as a code rather than as
  /// prose.
  final String? specialityCode;

  /// Whether the enrolment is active. Null when the portal does not say, and
  /// then nothing is shown: a badge that is always there says nothing, and one
  /// that is sometimes absent because the field is missing would be worse.
  final bool? isActive;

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

  /// "310304-BENF Computer science", with whichever half the portal sent.
  String? get speciality {
    final List<String> parts = <String>[?specialityCode, ?programme];
    return parts.isEmpty ? null : parts.join(' ');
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
      other.specialityCode == specialityCode &&
      other.isActive == isActive &&
      other.year == year &&
      other.studentId == studentId;

  @override
  int get hashCode => Object.hashAll(<Object?>[
    username,
    name,
    group,
    programme,
    specialityCode,
    isActive,
    year,
    studentId,
  ]);

  @override
  String toString() => 'StudentProfile($username, ${group ?? 'no group'})';
}
