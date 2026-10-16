import 'package:meta/meta.dart';

/// The teaching period the whole app is anchored to.
///
/// It comes from the portal's own `date_range`, so week 1 is the Monday–Sunday
/// week containing the first lesson of the semester and every week number in
/// the app counts from there.
@immutable
final class Semester {
  const Semester({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
  });

  final String id;

  /// The portal does not name its semesters. Kept for logs and for the cache,
  /// never shown: what a student reads is the week number.
  final String name;

  /// Date-only.
  final DateTime startDate;

  /// Date-only, inclusive.
  final DateTime endDate;

  @override
  bool operator ==(Object other) =>
      other is Semester &&
      other.id == id &&
      other.name == name &&
      other.startDate == startDate &&
      other.endDate == endDate;

  @override
  int get hashCode => Object.hash(id, name, startDate, endDate);

  @override
  String toString() => 'Semester($name, $startDate–$endDate)';
}
