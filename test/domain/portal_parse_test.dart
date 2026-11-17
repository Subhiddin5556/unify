import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unify/data/portal/portal_details_parse.dart';
import 'package:unify/data/portal/portal_parse.dart';
import 'package:unify/domain/app_update.dart';
import 'package:unify/domain/models.dart';

import '../support/portal_reply.dart';

void main() {
  group('the schedule call', () {
    final PortalSchedule parsed = PortalParse.schedule(
      jsonDecode(kScheduleReply),
    );

    test('reads every entry, in the order the semester happens', () {
      expect(parsed.lessons.length, 4);
      expect(parsed.lessons.first.date, DateTime(2026, 9));
      expect(parsed.lessons.first.start, const LocalTime(8, 30));
      expect(parsed.lessons.last.date, DateTime(2026, 12, 25));
    });

    test('splits the subject code from its name', () {
      final DatedLesson first = parsed.lessons.first;
      expect(first.courseCode, 'SS 201');
      expect(first.subject, 'Culturology');
    });

    test('keeps the room, the teacher and the shared-lesson flag', () {
      final DatedLesson first = parsed.lessons.first;
      expect(first.room, '404 CS 2');
      expect(first.teacher, 'Safarbekov Osim');
      expect(first.isShared, isTrue);
      expect(parsed.lessons[2].isShared, isFalse);
    });

    test('reads the recitation flag the portal now sends', () {
      // `SS 207` is the row that matters: `Pr` / `practice`, like any
      // compulsory practical, and a recitation all the same. Nothing but the
      // flag can tell them apart.
      expect(parsed.lessons.last.isRecitation, isTrue);
      expect(parsed.lessons.last.type, LessonType.practice);
      expect(
        parsed.lessons.take(3).every((DatedLesson l) => l.isRecitation),
        isFalse,
      );
    });

    test('maps the portal lesson kinds onto the app\'s own', () {
      expect(parsed.lessons.first.type, LessonType.lecture);
      expect(parsed.lessons[2].type, LessonType.lab);
    });

    test('reads the register, including the note a teacher left', () {
      expect(parsed.lessons.first.status, AttendanceStatus.present);
      expect(parsed.lessons[1].status, AttendanceStatus.absent);
      expect(parsed.lessons[1].attendance?.note, 'Told the dean');
      // A null status is "not marked", not "absent" — the whole semester is
      // null until a teacher opens the register.
      expect(parsed.lessons[2].status, AttendanceStatus.notMarked);
      expect(parsed.lessons[2].attendance?.note, isNull);
    });

    test('anchors the semester to the date range the portal sent', () {
      expect(parsed.semester?.startDate, DateTime(2026, 9));
      expect(parsed.semester?.endDate, DateTime(2026, 12, 25));
      expect(parsed.semester?.id, '17');
    });

    test('no_data is false when there is a semester to show', () {
      expect(parsed.noData, isFalse);
    });
  });

  group('attendance', () {
    final PortalSchedule parsed = PortalParse.schedule(
      jsonDecode(kScheduleReply),
    );

    CourseAttendance of(String code) => parsed.attendance.firstWhere(
      (CourseAttendance c) => c.courseCode == code,
    );

    test('counts come across as sent', () {
      final CourseAttendance bio = of('BIO 108');
      expect(bio.courseName, 'Fundamentals of Biotechnology');
      expect(bio.present, 17);
      expect(bio.notMarked, 79);
      expect(bio.total, 96);
    });

    test('a rate is over the lessons someone decided about, not the semester', () {
      // The portal's own present_pct for this subject is 18, because it divides
      // by all 96 lessons including the 79 nobody has marked. A student who has
      // attended every lesson that was marked is at 100%.
      final CourseAttendance bio = of('BIO 108');
      expect(bio.percent, 100);
      expect(bio.marked, 17);
      expect(bio.expected, 17);
    });

    test('one absence out of six marked reads as 83%', () {
      final CourseAttendance chem = of('CHEM 201');
      expect(chem.expected, 6);
      expect(chem.attended, 5);
      expect(chem.percent, 83);
    });

    test('nothing marked yet has no rate at all, rather than zero', () {
      const CourseAttendance fresh = CourseAttendance(
        courseCode: 'BIO 201',
        courseName: 'Cell Biology',
        notMarked: 48,
        total: 48,
      );
      expect(fresh.rate, isNull);
      expect(fresh.percent, isNull);
      expect(fresh.hasAnyRecord, isFalse);
    });

    test('a subject on the timetable but missing from the summary is counted '
        'from its own lessons', () {
      // SS 207 appears once in `entries` and not at all in the summary.
      final CourseAttendance ethics = of('SS 207');
      expect(ethics.courseName, 'Ethics and Aesthetics');
      expect(ethics.total, 1);
      expect(ethics.notMarked, 1);
      expect(ethics.hasAnyRecord, isFalse);
    });

    test('a semester that has barely begun says so', () {
      expect(of('BIO 108').isMostlyUnmarked, isTrue);
      expect(of('SS 201').isMostlyUnmarked, isFalse);
    });

    test('the figure on Profile is the one the portal shows', () {
      // The bug as reported: "it counts two more than the real portal". Both
      // ways that could happen are in this one reply — two late marks, and a
      // subject the portal's summary leaves out that has an absence of its
      // own — and the answer still has to be the portal's eleven.
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[
          <String, Object?>{
            'date': '2026-09-01',
            'start_time': '08:30',
            'course': 'PE 101 — Physical Education',
            'attendance': <String, Object?>{'status': 'absent'},
          },
        ],
        'attendance_summary': <Object?>[
          <String, Object?>{
            'course_name': 'SS 201 — Culturology',
            'present': 30,
            'absent': 7,
            'late': 2,
            'total': 48,
          },
          <String, Object?>{
            'course_name': 'CHEM 201 — Organic Chemistry',
            'present': 30,
            'absent': 4,
            'late': 0,
            'total': 48,
          },
        ],
      });

      final CourseAttendance overall = overallAttendance(parsed.attendance);
      expect(overall.absent, 11);
      expect(
        overall.absences,
        11,
        reason: 'not 13: two late marks and one absence the portal cannot see',
      );
      expect(
        parsed.attendance,
        hasLength(3),
        reason: 'and PE 101 is still a subject on the list',
      );
    });

    test('a subject the two replies spell differently is counted once', () {
      // The bug this is here for: `attendance_summary` named the subject
      // without its code and `entries` named it with one, so the portal's own
      // figures were kept *and* the same lessons were counted again beside
      // them. Every absence in that subject showed up twice on Profile.
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[
          <String, Object?>{
            'date': '2026-09-01',
            'start_time': '08:30',
            'end_time': '09:20',
            'course': 'PE 101 — Physical Education',
            'attendance': <String, Object?>{'status': 'absent'},
          },
          <String, Object?>{
            'date': '2026-09-03',
            'start_time': '08:30',
            'end_time': '09:20',
            'course': 'CS-107 — Programming',
            'attendance': <String, Object?>{'status': 'absent'},
          },
        ],
        'attendance_summary': <Object?>[
          // No code at all on one, and a different dash on the other.
          <String, Object?>{
            'course_name': 'Physical Education',
            'present': 10,
            'absent': 1,
            'total': 24,
          },
          <String, Object?>{
            'course_name': 'CS 107 — Programming',
            'present': 8,
            'absent': 1,
            'total': 24,
          },
        ],
      });

      expect(parsed.attendance, hasLength(2));
      expect(
        overallAttendance(parsed.attendance).absent,
        2,
        reason: 'one absence each, counted once each',
      );
    });

    test('a subject genuinely absent from the summary is still counted', () {
      // The other half of the same decision: matching must not be so loose
      // that a subject the portal left out disappears from the screen.
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[
          <String, Object?>{
            'date': '2026-09-01',
            'start_time': '08:30',
            'end_time': '09:20',
            'course': 'BIO 203 — Genetics',
            'attendance': <String, Object?>{'status': 'absent'},
          },
        ],
        'attendance_summary': <Object?>[
          <String, Object?>{
            'course_name': 'CHEM 201 — Organic Chemistry',
            'present': 5,
            'absent': 0,
            'total': 24,
          },
        ],
      });

      expect(parsed.attendance, hasLength(2));
      expect(
        parsed.attendance.where((CourseAttendance c) => !c.fromPortal),
        hasLength(1),
        reason: 'BIO 203 is on the timetable, so it is on the list',
      );
      expect(
        overallAttendance(parsed.attendance).absent,
        0,
        reason:
            'but the figure on Profile is the portal\'s own, and the portal '
            'does not know about that absence either',
      );
    });
  });

  group('a student with nothing published', () {
    final PortalSchedule parsed = PortalParse.schedule(
      jsonDecode(kEmptyScheduleReply),
    );

    test('is no_data, with no semester and no lessons', () {
      expect(parsed.noData, isTrue);
      expect(parsed.lessons, isEmpty);
      expect(parsed.semester, isNull);
    });
  });

  group('replies that are wrong in the usual ways', () {
    test('a row with no date loses that row and nothing else', () {
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[
          <String, Object?>{'start_time': '08:30', 'course': 'X 101 — Nothing'},
          <String, Object?>{
            'date': '2026-09-01',
            'start_time': '08:30',
            'end_time': '09:20',
            'course': 'SS 201 — Culturology',
          },
        ],
      });
      expect(parsed.lessons.length, 1);
      expect(parsed.lessons.single.subject, 'Culturology');
    });

    test('a missing end time becomes a 50-minute lesson', () {
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[
          <String, Object?>{
            'date': '2026-09-01',
            'start_time': '08:30',
            'course': 'SS 201 — Culturology',
          },
        ],
      });
      expect(parsed.lessons.single.end, const LocalTime(9, 20));
    });

    test('numbers sent as strings still count', () {
      final PortalSchedule parsed = PortalParse.schedule(<String, Object?>{
        'attendance_summary': <Object?>[
          <String, Object?>{
            'course_name': 'SS 201 — Culturology',
            'present': '21',
            'absent': '1',
            'total': '48',
          },
        ],
      });
      expect(parsed.attendance.single.present, 21);
      expect(parsed.attendance.single.percent, 95);
    });

    test('an HTML error page is no data rather than a crash', () {
      expect(PortalParse.schedule('<html>502</html>').noData, isTrue);
      expect(PortalParse.schedule(null).noData, isTrue);
    });
  });

  group('lesson kinds', () {
    test('the portal\'s codes, in both alphabets', () {
      expect(PortalParse.lessonType('theory', 'Th'), LessonType.lecture);
      expect(PortalParse.lessonType('laboratory', 'Lab'), LessonType.lab);
      expect(PortalParse.lessonType('practice', 'Pr'), LessonType.practice);
      expect(PortalParse.lessonType('seminar', 'Sem'), LessonType.seminar);
      expect(PortalParse.lessonType('лекция', null), LessonType.lecture);
      expect(PortalParse.lessonType('практика', null), LessonType.practice);
    });

    test('an exam is a kind of its own, so December is readable', () {
      expect(PortalParse.lessonType('exam', 'Ex'), LessonType.exam);
      expect(PortalParse.lessonType('final_exam', null), LessonType.exam);
      expect(PortalParse.lessonType('midterm', null), LessonType.exam);
      expect(PortalParse.lessonType('экзамен', null), LessonType.exam);
    });

    test('a recitation is flagged, in either alphabet', () {
      // What the before-class reminder now reads to decide whether to say
      // "attendance is not required", so it is pinned here rather than left
      // to the loose classification above: `recit` lands in
      // `LessonType.practice`, which on its own cannot tell a recitation from
      // a practical that is compulsory.
      DatedLesson only(String? code, String? label) =>
          PortalParse.schedule(<String, Object?>{
            'entries': <Object?>[
              <String, Object?>{
                'date': '2026-09-01',
                'start_time': '08:30',
                'course': 'SS 201 \u2014 Culturology',
                'lesson_type_code': code,
                'lesson_type': label,
              },
            ],
          }).lessons.single;

      expect(only('recitation', 'Recit').isRecitation, isTrue);
      expect(only(null, 'Recit').isRecitation, isTrue);
      expect(
        only(
          '\u043a\u043e\u043d\u0441\u0443\u043b\u044c\u0442\u0430\u0446\u0438\u044f',
          null,
        ).isRecitation,
        isTrue,
      );
      expect(only('theory', 'Th').isRecitation, isFalse);
      expect(only('laboratory', 'Lab').isRecitation, isFalse);
      expect(only('practice', 'Pr').isRecitation, isFalse);
    });

    test('the flag wins over the label, and the label stands in for it', () {
      // `is_recitation` arrived on 17 November 2026. Until it did, the label
      // was the only thing to go on, and it is not enough: half the
      // recitations in the semester are typed `Pr` like every compulsory
      // practical, so they read as compulsory and a student was told to turn
      // up to a class nobody was taking a register at.
      //
      // So the flag is the answer wherever it is sent, in both directions —
      // and the label is still read where it is not, because that is what an
      // older deployment of the portal sends and those recitations are
      // recognised today.
      DatedLesson row(Map<String, Object?> fields) =>
          PortalParse.schedule(<String, Object?>{
            'entries': <Object?>[
              <String, Object?>{
                'date': '2026-09-01',
                'start_time': '08:30',
                'course': 'SS 207 — Ethics and Aesthetics',
                ...fields,
              },
            ],
          }).lessons.single;

      // The pairing from the live reply: a practical that is a recitation.
      expect(
        row(<String, Object?>{
          'lesson_type_code': 'practice',
          'lesson_type': 'Pr',
          'is_recitation': true,
        }).isRecitation,
        isTrue,
      );
      // And the other way: the registry says no, whatever it is called.
      expect(
        row(<String, Object?>{
          'lesson_type_code': 'recitation',
          'lesson_type': 'Recit',
          'is_recitation': false,
        }).isRecitation,
        isFalse,
      );
      // Sent the way a Django API sometimes sends a boolean.
      expect(
        row(<String, Object?>{'is_recitation': 'true'}).isRecitation,
        isTrue,
      );
      expect(row(<String, Object?>{'is_recitation': 1}).isRecitation, isTrue);

      // Absent, null, or a word the app cannot read: back to the label.
      expect(
        row(<String, Object?>{
          'lesson_type_code': 'practice',
          'lesson_type': 'Pr',
        }).isRecitation,
        isFalse,
      );
      expect(
        row(<String, Object?>{
          'lesson_type_code': 'recitation',
          'lesson_type': 'Recit',
        }).isRecitation,
        isTrue,
      );
      expect(
        row(<String, Object?>{
          'lesson_type_code': 'recitation',
          'is_recitation': null,
        }).isRecitation,
        isTrue,
      );
      expect(
        row(<String, Object?>{
          'lesson_type_code': 'recitation',
          'is_recitation': 'perhaps',
        }).isRecitation,
        isTrue,
      );
    });

    test('a kind nobody has seen before is not an error', () {
      expect(PortalParse.lessonType('workshop', 'Wk'), LessonType.other);
      expect(PortalParse.lessonType(null, null), LessonType.other);
    });
  });

  group('what the portal says about the app', () {
    AppRelease release(Map<String, Object?> json) => PortalParse.schedule(
      <String, Object?>{'entries': const <Object?>[], ...json},
    ).release;

    test('nothing, which is what every reply says today', () {
      // The field does not exist yet. Until it does, every launch reads an
      // empty block and the app says nothing about versions — so this is the
      // case that has to be right, and the one every student is in.
      expect(release(const <String, Object?>{}), AppRelease.none);
      expect(
        PortalParse.schedule(jsonDecode(kScheduleReply)).release.isEmpty,
        isTrue,
      );
    });

    test('the block, in the shape to ask the portal team for', () {
      final AppRelease published = release(<String, Object?>{
        'app': <String, Object?>{
          'minimum': '1.3.0',
          'latest': '1.4.0',
          'message': 'The register moved.',
          'android_url': 'play',
          'ios_url': 'store',
        },
      });
      expect(published.minimum, '1.3.0');
      expect(published.latest, '1.4.0');
      expect(published.message, 'The register moved.');
      expect(published.androidUrl, 'play');
      expect(published.iosUrl, 'store');
    });

    test('under whichever of the plausible names it arrives', () {
      // Read the way every other field here is read, because the shape is not
      // ours to choose: whoever adds it will call it whatever their codebase
      // calls things, and finding out it was `min_version` should not be a
      // release of the app.
      expect(
        release(<String, Object?>{
          'mobile_app': <String, Object?>{'min_version': '2.0.0'},
        }).minimum,
        '2.0.0',
      );
      expect(
        release(<String, Object?>{
          'client': <String, Object?>{'required': '2.0.0'},
        }).minimum,
        '2.0.0',
      );
      expect(
        release(<String, Object?>{
          'app': <String, Object?>{'newest': '2.1.0'},
        }).latest,
        '2.1.0',
      );
    });

    test('or flat at the top, under a name that could only mean this', () {
      // A bare `minimum` at the root of a timetable reply could mean anything
      // at all, so only the prefixed spellings are read there.
      expect(
        release(<String, Object?>{'min_app_version': '1.3.0'}).minimum,
        '1.3.0',
      );
      expect(
        release(<String, Object?>{'latest_app_version': '1.4.0'}).latest,
        '1.4.0',
      );
      expect(release(<String, Object?>{'minimum': '1.3.0'}).minimum, isNull);
    });

    test('with the links nested, as an API that groups them would send', () {
      expect(
        release(<String, Object?>{
          'app': <String, Object?>{
            'minimum': '1.3.0',
            'urls': <String, Object?>{'android': 'play', 'ios': 'store'},
          },
        }).androidUrl,
        'play',
      );
    });

    test('and a block that is there but empty is still nothing', () {
      expect(
        release(<String, Object?>{'app': const <String, Object?>{}}),
        AppRelease.none,
      );
      expect(
        release(<String, Object?>{'app': 'not an object'}),
        AppRelease.none,
      );
    });
  });

  group('the sign-in reply', () {
    test('finds the token whatever it is called', () {
      expect(PortalParse.token(<String, Object?>{'token': 'abc'}), 'abc');
      expect(PortalParse.token(<String, Object?>{'access': 'abc'}), 'abc');
      expect(
        PortalParse.token(<String, Object?>{'access_token': 'abc'}),
        'abc',
      );
      expect(
        PortalParse.token(<String, Object?>{
          'data': <String, Object?>{'token': 'abc'},
        }),
        'abc',
      );
      expect(PortalParse.token(<String, Object?>{'ok': true}), isNull);
    });

    test('reads the student, and falls back to what they typed', () {
      final StudentProfile named = PortalDetailsParse.student(<String, Object?>{
        'full_name': 'Azam Barotov',
        'group': 'CS-2A',
        'faculty': 'Computer Science',
      }, username: '210145');
      expect(named.displayName, 'Azam Barotov');
      expect(named.group, 'CS-2A');
      expect(named.programme, 'Computer Science');
      expect(named.affiliation, 'CS-2A');

      final StudentProfile bare = PortalDetailsParse.student(<String, Object?>{
        'token': 'abc',
      }, username: '210145');
      expect(bare.displayName, '210145');
      expect(bare.affiliation, isNull);
    });

    test(
      'reads a student nested under the shape an API usually wraps it in',
      () {
        final StudentProfile nested = PortalDetailsParse.student(
          <String, Object?>{
            'token': 'abc',
            'student': <String, Object?>{
              'full_name': 'Azam Barotov',
              'group': 'CS-2A',
            },
          },
          username: '210145',
        );
        expect(nested.name, 'Azam Barotov');
        expect(nested.group, 'CS-2A');
      },
    );
  });

  group('the profile call', () {
    test('a name sent in parts is assembled surname first', () {
      // Which is how the portal writes a name everywhere else: the teacher on
      // a lesson is "Safarbekov Osim", not "Osim Safarbekov".
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'first_name': 'Abubakr',
        'last_name': 'Sharipov',
        'patronymic': 'Davlatovich',
      }, username: '210145');
      expect(details.student.displayName, 'Sharipov Abubakr Davlatovich');
    });

    test('a whole name wins over parts', () {
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'full_name': 'Sharipov Abubakr',
        'first_name': 'Abubakr',
      }, username: '210145');
      expect(details.student.displayName, 'Sharipov Abubakr');
    });

    test('a bare name is the whole name when nothing sits beside it', () {
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'name': 'Azam Barotov',
      }, username: '210145');
      expect(details.student.displayName, 'Azam Barotov');
    });

    test('a bare name is a given name when a surname sits beside it', () {
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'name': 'Azam',
        'surname': 'Barotov',
      }, username: '210145');
      expect(details.student.displayName, 'Barotov Azam');
    });

    test('the fields the portal really sends, as it really sends them', () {
      // Copied from a live reply, which is the only reason to trust any of
      // these names: course_year rather than year. It was missed by a list of
      // plausible spellings, and it was invisible on screen — a year that
      // never appeared. `status` is in the fixture because the portal really
      // sends it; nothing reads it any more, which is the point of leaving it
      // here to be ignored.
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'student_id': 62,
        'student_code': '250311024',
        'full_name': 'Nizar Muhammad',
        'speciality': 'Computer science (2025)',
        'course_year': 2,
        'group': '',
        'status': 'active',
      }, username: '250311024');

      expect(details.student.displayName, 'Nizar Muhammad');
      expect(details.student.programme, 'Computer science (2025)');
      expect(details.student.year, '2');
      expect(details.student.studentId, '62');
      expect(
        details.absenceHours,
        isNull,
        reason: 'the reply carries no absence figure at all',
      );
      expect(details.absenceLimit, isNull);
    });

    test('the student code they typed stands in when nothing is sent', () {
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'status': 'active',
      }, username: '210145');
      expect(details.student.displayName, '210145');
      expect(details.absenceHours, isNull);
    });

    test('absence hours under any of the names they might arrive under', () {
      for (final MapEntry<String, Object?> field in <String, Object?>{
        'absence_hours': 30,
        'missed_hours': 30,
        'propuski': 30,
        // Sent as a string, which a Django serialiser does for a decimal.
        'absence_hours_total': '30',
      }.entries) {
        final PortalDetails details = PortalDetailsParse.parse(
          <String, Object?>{field.key: field.value},
          username: '210145',
        );
        expect(details.absenceHours, 30, reason: 'under ${field.key}');
      }
    });

    test('hours and a limit nested in an attendance object', () {
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'attendance': <String, Object?>{'hours': 30, 'limit': 36},
      }, username: '210145');
      expect(details.absenceHours, 30);
      expect(details.absenceLimit, 36);
    });

    test('a number that is not an absence is left alone', () {
      // The reply will have other numbers in it, and reading one of them as
      // "hours missed" would put a wrong figure under a warning banner.
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'year': 2,
        'course': 2,
        'credits': 30,
        'gpa': 3.4,
      }, username: '210145');
      expect(details.absenceHours, isNull);
      expect(details.absenceLimit, isNull);
    });

    test('zero hours is an answer, and not a missing field', () {
      final PortalDetails details = PortalDetailsParse.parse(<String, Object?>{
        'absence_hours': 0,
        'absence_limit': 36,
      }, username: '210145');
      expect(details.absenceHours, 0);
    });

    test('a limit under any of the names it might arrive under', () {
      // The one number the portal does not send and the app cannot derive, so
      // every plausible spelling is read. A guess that turns out right saves a
      // release; a guess that does not is a string in a list.
      for (final String name in <String>[
        'absence_limit',
        'absence_hours_limit',
        'max_absence_hours',
        'max_absences',
        'allowed_absences',
        'absence_norm',
        'absence_allowed',
        'hours_limit',
        'propusk_limit',
      ]) {
        final PortalDetails details = PortalDetailsParse.parse(
          <String, Object?>{name: 36},
          username: '210145',
        );
        expect(details.absenceLimit, 36, reason: 'under $name');
      }
    });

    test('a bare limit is read only inside something about absences', () {
      // `limit` on its own could be anything — a page size, a credit cap — and
      // reading it as an allowance would put a wrong denominator under a
      // warning banner. Inside a container that says it is about absences, it
      // is unambiguous.
      expect(
        PortalDetailsParse.parse(<String, Object?>{
          'limit': 20,
        }, username: '210145').absenceLimit,
        isNull,
      );
      expect(
        PortalDetailsParse.parse(<String, Object?>{
          'absences': <String, Object?>{'limit': 20},
        }, username: '210145').absenceLimit,
        20,
      );
    });
  });

  group('the schedule reply reads absences the same way profile/ does', () {
    // A stated limit may arrive *either* on `profile/` or at the
    // top of the schedule reply, so the two parsers have to be equally good at
    // finding it. They were not: `profile/` knew seventeen spellings and this
    // one knew three, which meant the portal could answer the request in the
    // documented way and the app would still show the stated figure.
    test('the limit at the top of the schedule reply', () {
      final PortalSchedule schedule = PortalParse.schedule(<String, Object?>{
        'date_range': <String, Object?>{
          'first': '2026-09-01',
          'last': '2026-12-25',
        },
        'absence_hours': 30,
        'absence_norm': 36,
        'entries': <Object?>[],
        'attendance_summary': <Object?>[],
      });

      expect(schedule.absenceHours, 30);
      expect(
        schedule.absenceLimit,
        36,
        reason: 'absence_norm is one of the spellings profile/ already read',
      );
    });

    test('and nested, as profile/ accepts it nested', () {
      final PortalSchedule schedule = PortalParse.schedule(<String, Object?>{
        'attendance': <String, Object?>{'hours': 12, 'limit': 40},
        'entries': <Object?>[],
        'attendance_summary': <Object?>[],
      });

      expect(schedule.absenceHours, 12);
      expect(schedule.absenceLimit, 40);
    });

    test('and today, where the reply carries neither', () {
      final PortalSchedule schedule = PortalParse.schedule(<String, Object?>{
        'entries': <Object?>[],
        'attendance_summary': <Object?>[],
      });

      expect(schedule.absenceHours, isNull);
      expect(schedule.absenceLimit, isNull);
    });
  });
}
