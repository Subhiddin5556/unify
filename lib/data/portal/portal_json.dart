import '../../domain/dates.dart';
import '../../domain/local_time.dart';

/// Reading JSON that is nearly, but not exactly, what was promised.
///
/// Every field the portal sends arrives as `Object?`, and a university API is
/// allowed to send `"19"` where it sent `19` last term, or to drop a key
/// entirely for one student. These readers never throw and never return a
/// half-built value: the caller gets the thing or it gets null, and decides
/// whether that loses a field or a row.
abstract final class Json {
  static List<Object?> list(Object? raw) =>
      raw is List<Object?> ? raw : const <Object?>[];

  static Map<String, Object?> map(Object? raw) =>
      raw is Map<String, Object?> ? raw : const <String, Object?>{};

  /// Trimmed, and null rather than empty — an empty room is no room.
  static String? string(Object? raw) {
    if (raw == null) {
      return null;
    }
    final String text = raw.toString().trim();
    return text.isEmpty ? null : text;
  }

  /// The first of [keys] that holds anything. Lets one reader cope with an API
  /// that calls a subject `course` in one call and `subject_name` in the next.
  static String? first(Map<String, Object?> row, List<String> keys) {
    for (final String key in keys) {
      final String? value = string(row[key]);
      if (value != null) {
        return value;
      }
    }
    return null;
  }

  static int integer(Object? raw) => switch (raw) {
    final num value => value.round(),
    final String value => int.tryParse(value.trim()) ?? 0,
    _ => 0,
  };

  /// A decimal written with either separator — `3.5` and `3,5` both happen.
  static double? number(Map<String, Object?> row, List<String> keys) {
    for (final String key in keys) {
      final double? value = decimal(row[key]);
      if (value != null) {
        return value;
      }
    }
    return null;
  }

  static double? decimal(Object? raw) {
    if (raw is num) {
      return raw.toDouble();
    }
    if (raw is String) {
      return double.tryParse(raw.trim().replaceAll(',', '.'));
    }
    return null;
  }

  static bool boolean(Object? raw) => switch (raw) {
    final bool value => value,
    final num value => value != 0,
    final String value => <String>[
      'true',
      '1',
      'yes',
    ].contains(value.trim().toLowerCase()),
    _ => false,
  };

  /// `2026-09-01`, and the full timestamps a REST API mixes in with them.
  ///
  /// The time of day is always dropped. A lesson's date is a calendar day, and
  /// keeping midnight in a local `DateTime` is how a day gets off by one the
  /// first time the clocks change.
  static DateTime? date(Object? raw) {
    final String? text = string(raw);
    if (text == null) {
      return null;
    }
    final DateTime? parsed = DateTime.tryParse(text);
    return parsed == null ? null : Dates.only(parsed);
  }

  static LocalTime? time(Object? raw) {
    final String? text = string(raw);
    return text == null ? null : LocalTime.tryParse(text);
  }
}
