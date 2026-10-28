import 'package:meta/meta.dart';

import '../../domain/models/student.dart';
import 'portal_json.dart';

/// `GET /api/mobile/profile/` — who the student is, and how much they have
/// missed.
///
/// Two things the app could not get anywhere else live on this one reply:
///
/// * **A real name.** Until this call, Profile could only show the student
///   code someone typed to sign in, because the login reply does not always
///   mention a name. A name may arrive whole (`full_name`, `fio`) or in parts
///   (`last_name`, `first_name`, `patronymic`), and the parts are assembled
///   surname-first, which is how the portal writes a name everywhere else —
///   `Safarbekov Osim` on a lesson, not `Osim Safarbekov`.
/// * **The absence hours and the limit.** The portal's web profile shows
///   "Absence hours this semester: 30 / 36", and that is the number a student
///   is judged on. The app counted lessons instead, because nothing in any
///   reply carried hours — which is true but is not the dean's office's
///   figure, so the two disagreed. `docs/portal-api.md`.
///
/// The shape of this reply has not been seen from outside Tajikistan, so
/// nothing here insists on a spelling: every field is looked for under every
/// name it might plausibly arrive under, at the top level or one container
/// deep, and a field nobody sent costs a line on a screen and nothing else.
/// `PortalApi` prints what the reply actually said in a debug build, which is
/// how this list gets shortened to the truth.
abstract final class PortalDetailsParse {
  /// Who signed in. [username] is what they typed, and stands in whenever the
  /// portal says nothing about them at all.
  static StudentProfile student(Object? json, {required String username}) {
    final Map<String, Object?> source = _profileObject(json);
    return StudentProfile(
      username:
          Json.first(source, <String>['username', 'login', 'student_code']) ??
          username,
      name: _name(source),
      group: Json.first(source, <String>[
        'group',
        'group_name',
        'student_group',
        'class',
      ]),
      programme: Json.first(source, <String>[
        'major',
        'programme',
        'program',
        'speciality',
        'specialty',
        'faculty',
        'department',
        'direction',
      ]),
      specialityCode: Json.first(source, <String>[
        'speciality_code',
        'specialty_code',
        'programme_code',
        'major_code',
        'code',
      ]),
      isActive: _isActive(source),
      year: Json.first(source, <String>[
        'year',
        'study_year',
        // What the portal actually sends. The others stay: this list is the
        // whole of what the app knows about how a year might be spelled, and
        // a portal that renames a field should cost nobody a release.
        'course_year',
        'course',
        'course_number',
        'grade',
      ]),
      studentId: Json.first(source, <String>[
        'student_id',
        'student_number',
        'record_book',
        'id',
      ]),
    );
  }

  /// A real name and surname, whole or in parts.
  ///
  /// Whole wins: `full_name` or `fio` is the portal's own spelling of how this
  /// person is called, and nothing the app assembles can improve on it. Parts
  /// are assembled surname-first — `Safarbekov Osim`, which is how every
  /// teacher's name in the schedule reply is written — because a student whose
  /// phone calls them by their first name alone is not what the portal's own
  /// profile page shows them.
  ///
  /// A bare `name` is ambiguous: it is the whole name on one portal and the
  /// given name on another. It is read as a part when a surname sits beside
  /// it, and as the whole thing when nothing else does.
  static String? _name(Map<String, Object?> source) {
    final String? whole = Json.first(source, <String>[
      'full_name',
      'fullname',
      'student_name',
      'student_full_name',
      'fio',
      'display_name',
    ]);
    if (whole != null) {
      return whole;
    }

    final String? family = Json.first(source, <String>[
      'last_name',
      'lastname',
      'surname',
      'family_name',
      'familiya',
    ]);
    final String? given = Json.first(source, <String>[
      'first_name',
      'firstname',
      'given_name',
      'name',
      'ism',
    ]);
    final String? middle = Json.first(source, <String>[
      'middle_name',
      'patronymic',
      'second_name',
      'father_name',
      'otchestvo',
    ]);

    if (family == null && middle == null) {
      return given;
    }
    final List<String> parts = <String>[?family, ?given, ?middle];
    return parts.isEmpty ? null : parts.join(' ');
  }

  static Map<String, Object?> _profileObject(Object? json) {
    final Map<String, Object?> source = Json.map(json);
    for (final String key in <String>['student', 'profile', 'user', 'data']) {
      final Object? nested = source[key];
      if (nested is Map<String, Object?>) {
        return nested;
      }
    }
    return source;
  }

  /// Hours missed this semester, however the portal spells it.
  static const List<String> hourFields = <String>[
    'absence_hours',
    'absences_hours',
    'absent_hours',
    'hours_absent',
    'hours_missed',
    'missed_hours',
    'skipped_hours',
    'total_absence_hours',
    'absence_hours_total',
    'propusk_hours',
    'propuski',
    'propusk',
  ];

  /// The hours allowed before a student can be barred from exams.
  static const List<String> limitFields = <String>[
    'absence_limit',
    'absence_hours_limit',
    'absences_limit',
    'max_absence_hours',
    'max_absences',
    'allowed_absence_hours',
    'absence_norm',
    'absence_max',
    'hours_limit',
  ];

  /// A container that would hold the two of them together.
  static const List<String> _attendanceKeys = <String>[
    'absence',
    'absences',
    'attendance',
    'propusk',
  ];

  /// What such a container calls the figure, and the limit.
  static const List<String> _innerHours = <String>[
    'hours',
    'used',
    'count',
    'value',
    'total',
  ];
  static const List<String> _innerLimit = <String>[
    'limit',
    'max',
    'norm',
    'allowed',
  ];

  static PortalDetails parse(Object? json, {required String username}) {
    final Map<String, Object?> source = Json.map(json);
    return PortalDetails(
      student: PortalDetailsParse.student(json, username: username),
      absenceHours: _find(source, hourFields, _innerHours),
      absenceLimit: _find(source, limitFields, _innerLimit),
    );
  }

  /// Whether the enrolment is active, however the portal words it.
  ///
  /// It sends `status: "active"` — a string, where the app had only ever
  /// looked for a boolean under `is_active` or `active`, so the badge never
  /// appeared for anybody. Null when the portal says nothing, because a badge
  /// that is sometimes missing for want of a field is worse than no badge:
  /// the screen shows it only when the answer is a real yes.
  static bool? _isActive(Map<String, Object?> source) {
    for (final String key in <String>['is_active', 'active']) {
      if (source.containsKey(key)) {
        return Json.boolean(source[key]);
      }
    }
    final String? status = Json.first(source, <String>[
      'status',
      'student_status',
      'enrolment_status',
      'enrollment_status',
    ]);
    if (status == null) {
      return null;
    }
    final String word = status.trim().toLowerCase();
    // Only a word the portal has actually used is read as yes. Anything else
    // — expelled, suspended, graduated, a spelling nobody here has seen — is
    // not an active enrolment, and is certainly not a badge.
    return <String>['active', 'studying', 'enrolled', 'faol'].contains(word);
  }

  /// A whole number under any of [names], at the top level, inside the
  /// object the student's own details came in, or inside an attendance
  /// container under any of [inner].
  ///
  /// Deliberately shallow. A recursive search of an unknown reply finds
  /// numbers that happen to be called the right thing in the wrong place, and
  /// a wrong absence figure is worse than none at all.
  static int? _find(
    Map<String, Object?> source,
    List<String> names,
    List<String> inner,
  ) {
    final int? direct = _count(source, names);
    if (direct != null) {
      return direct;
    }

    for (final MapEntry<String, Object?> entry in source.entries) {
      final Object? value = entry.value;
      if (value is! Map<String, Object?>) {
        continue;
      }
      // `{"student": {"absence_hours": 30}}` — the same field, nested.
      final int? nested = _count(value, names);
      if (nested != null) {
        return nested;
      }
      // `{"attendance": {"hours": 30, "limit": 36}}` — the figure named by
      // what contains it rather than by itself.
      if (_attendanceKeys.any(entry.key.toLowerCase().contains)) {
        final int? within = _count(value, inner);
        if (within != null) {
          return within;
        }
      }
    }
    return null;
  }

  /// A number the portal may have sent as a number, as a string, or not at
  /// all. Zero is an answer; absent is not.
  static int? _count(Map<String, Object?> source, List<String> names) {
    for (final String name in names) {
      final Object? raw = source[name];
      if (raw is num) {
        return raw.round();
      }
      if (raw is String) {
        final int? parsed = int.tryParse(raw.trim());
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }
}

/// What `GET profile/` came back with.
@immutable
final class PortalDetails {
  const PortalDetails({
    required this.student,
    this.absenceHours,
    this.absenceLimit,
  });

  /// Only what the reply itself said. Merged over what the app already knows
  /// by `StudentProfile.mergedWith`, so a field this reply leaves out keeps
  /// whatever the login reply gave it.
  final StudentProfile student;

  /// Hours missed this semester, and the limit. Null when the portal does not
  /// send them, which is when the attendance card goes back to counting
  /// lessons.
  final int? absenceHours;
  final int? absenceLimit;
}
