/// Parsing for the day column of an imported timetable.
///
/// Weeks start on Monday, so 1 = Monday … 7 = Sunday, matching
/// `DateTime.monday`…`DateTime.sunday`.
abstract final class Weekday {
  static const List<String> _full = <String>[
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  /// Accepts `Monday`, `Mon`, `monday`, ` MONDAY `, or `1`–`7`.
  ///
  /// Returns null for anything else, so the import validator can name the row.
  static int? tryParse(String input) {
    final String text = input.trim().toLowerCase();
    if (text.isEmpty) {
      return null;
    }

    final int? number = int.tryParse(text);
    if (number != null) {
      return number >= 1 && number <= 7 ? number : null;
    }

    for (int i = 0; i < _full.length; i++) {
      final String name = _full[i];
      if (text == name || text == name.substring(0, 3)) {
        return i + 1;
      }
    }
    return null;
  }

  /// `Monday`. Display names come from localisation; this is for diagnostics
  /// and for the import preview.
  static String name(int weekday) =>
      '${_full[weekday - 1][0].toUpperCase()}${_full[weekday - 1].substring(1)}';
}
