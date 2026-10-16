/// The portal names a subject in one string: `SS 201 — Culturology`.
///
/// The code and the name are different things on screen — the code is the short
/// label on a row, the name is the title on a sheet — and they arrive glued
/// together in both the schedule and the attendance summary. Splitting them in
/// one tested place keeps those two callers from drifting apart.
abstract final class CourseLabel {
  /// `SS 201 — Culturology` → code `SS 201`, name `Culturology`.
  ///
  /// A code is letters then digits, which is what every code in the university's
  /// catalogue looks like. Anything else comes back whole as the name: splitting
  /// on the dash alone would turn `Russian - Tajik Translation` into a subject
  /// called "Tajik Translation" taught under the code "Russian".
  static ({String? code, String name}) parse(String raw) {
    final String text = raw.trim();
    if (text.isEmpty) {
      return (code: null, name: '');
    }

    final RegExpMatch? match = _pattern.firstMatch(text);
    if (match == null) {
      return (code: null, name: text);
    }
    return (code: match.group(1)!.trim(), name: match.group(2)!.trim());
  }

  /// Two to six letters, a number, and optionally a letter after it: `SS 201`,
  /// `CHEM 201`, `MATH 101A`, `CS107`, `CS-107`. Then either a dash — em, en or
  /// plain, spaced or not, because every system in a university eventually
  /// types all three — or just a space before the name.
  static final RegExp _pattern = RegExp(
    r'^([A-Za-z]{2,6}[\s-]?\d{2,4}[A-Za-z]?)(?:\s*[—–-]\s*|\s+)(.+)$',
  );
}
