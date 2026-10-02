import 'dart:math';

/// Course and admin codes.
///
/// Readme §11: a code is normalised to uppercase letters and digits before it is
/// checked, so a student can paste `cs-2a 26` out of a message and it still
/// works, and typing in lower case is never a failure.
abstract final class UnifyCode {
  /// A course code is exactly this long.
  static const int courseLength = 6;

  /// An admin code is at least this long. The code field only offers the long
  /// form past [courseLength] characters, which is what keeps the admin path
  /// invisible to students.
  static const int minAdminLength = 12;

  static const int maxLength = 32;

  /// No look-alike characters: no O/0, no I/1/l, no S/5 confusion in practice.
  /// A code gets read aloud and copied by hand, so this matters.
  static const String alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static final RegExp _disallowed = RegExp('[^A-Z0-9]');

  /// Uppercase, letters and digits only. Spaces, dashes and anything else go.
  static String normalize(String input) =>
      input.toUpperCase().replaceAll(_disallowed, '');

  /// Could this be a course code at all?
  static bool looksLikeCourseCode(String normalized) =>
      normalized.length == courseLength;

  /// Long enough to be worth checking against the admin hash.
  static bool couldBeAdminCode(String normalized) =>
      normalized.length >= minAdminLength;

  /// A new join code, from [alphabet].
  static String generate(Random random) => String.fromCharCodes(
    Iterable<int>.generate(
      courseLength,
      (_) => alphabet.codeUnitAt(random.nextInt(alphabet.length)),
    ),
  );
}
