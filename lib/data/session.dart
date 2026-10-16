import 'package:meta/meta.dart';

import '../domain/models.dart';

/// Who this device is signed in as, or nobody.
///
/// Unify has no account of its own: this is the student's portal identity, and
/// it is read back from the keystore on each launch rather than kept anywhere a
/// backup could reach.
@immutable
final class Session {
  const Session({this.student});

  static const Session empty = Session();

  final StudentProfile? student;

  bool get isSignedIn => student != null;

  String? get username => student?.username;

  @override
  bool operator ==(Object other) =>
      other is Session && other.student == student;

  @override
  int get hashCode => student.hashCode;

  @override
  String toString() => 'Session(${student?.username ?? 'signed out'})';
}
