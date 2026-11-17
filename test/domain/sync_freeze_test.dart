import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unify/data/cache/timetable_cache.dart';
import 'package:unify/data/missing_endpoints.dart';
import 'package:unify/data/photo_cache.dart';
import 'package:unify/data/portal/portal_api.dart';
import 'package:unify/data/portal/portal_client.dart';
import 'package:unify/data/portal/portal_credentials.dart';
import 'package:unify/data/portal/portal_repository.dart';
import 'package:unify/data/repository.dart';
import 'package:unify/data/sync_policy.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';

/// What a change published today is allowed to rewrite, over two real syncs.
///
/// `schedule_diff_test.dart` pins the rule as a function. This drives it
/// through the repository and the cache, because the rule is only worth
/// anything if the thing that survives a sync is the thing that was recorded —
/// and that involves the codec, the cache key and the order the repository
/// does its work in, none of which a pure test touches.
void main() {
  final DateTime monday = DateTime(2026, 11, 16);
  final DateTime tuesday = DateTime(2026, 11, 17);

  /// A portal whose reply the test replaces between syncs.
  ({PortalRepository repository, void Function(String) answer}) portal(
    String first,
  ) {
    DateTime now = DateTime(2026, 11, 17, 9);
    String reply = first;

    const Map<String, String> json = <String, String>{
      'content-type': 'application/json',
    };

    final MockClient client = MockClient((http.Request request) async {
      final String path = request.url.pathSegments
          .where((String segment) => segment.isNotEmpty)
          .last;
      return switch (path) {
        'login' => http.Response('{"token":"t1"}', 200, headers: json),
        'schedule' => http.Response(reply, 200, headers: json),
        _ => http.Response('{"detail":"not found"}', 404, headers: json),
      };
    });

    final PortalRepository repository = PortalRepository(
      PortalApi(
        PortalClient(
          httpClient: client,
          baseUrl: 'https://portal.dii.tj/api/mobile/',
          apiKey: 'test-key',
        ),
      ),
      InMemoryPortalCredentials(
        const PortalSession(
          student: StudentProfile(username: '210145'),
          token: 't1',
          password: 'hunter2',
        ),
      ),
      InMemoryTimetableCache(),
      InMemoryPhotoCache(),
      // A pull is what the second sync is, so the clock has to move past the
      // floor between the two or the gate answers with the cache.
      now: () => now = now.add(SyncPolicy.pullFloor * 2),
      missing: InMemoryMissingEndpoints(),
    );

    return (repository: repository, answer: (String next) => reply = next);
  }

  String reply(List<Map<String, Object?>> entries) =>
      jsonEncode(<String, Object?>{
        'date_range': <String, Object?>{
          'first': '2026-09-01',
          'last': '2026-12-25',
        },
        'active_semester_id': 17,
        'entries': entries,
        'attendance_summary': const <Object?>[],
        'no_data': false,
      });

  Map<String, Object?> entry({
    required DateTime date,
    String course = 'SS 207 — Ethics and Aesthetics',
    String time = '14:00',
    String room = '404 CS 2',
    String type = 'Pr',
    String code = 'practice',
    bool? isRecitation,
    String? status,
  }) => <String, Object?>{
    'date':
        '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
    'start_time': time,
    'end_time': '14:50',
    'course': course,
    'lesson_type': type,
    'lesson_type_code': code,
    'teacher': 'Berdyyev Yazgeldi',
    'room': room,
    'is_locked': false,
    'is_recitation': ?isRecitation,
    'attendance': <String, Object?>{'status': status, 'note': ''},
  };

  Future<TimetableData> syncTwice({
    required List<Map<String, Object?>> before,
    required List<Map<String, Object?>> after,
  }) async {
    final ({PortalRepository repository, void Function(String) answer}) p =
        portal(reply(before));
    await p.repository.sync(force: true);
    p.answer(reply(after));
    final SyncOutcome second = await p.repository.sync(force: true);
    return (second as Synced).snapshot.data;
  }

  test(
    'a new flag reaches the days ahead and leaves the days behind',
    () async {
      // The whole of what was asked for, end to end. `is_recitation` arrives on
      // the second reply and says the same thing about both days; only the day
      // that has not happened yet is allowed to hear it.
      final TimetableData data = await syncTwice(
        before: <Map<String, Object?>>[
          entry(date: monday),
          entry(date: tuesday.add(const Duration(days: 1))),
        ],
        after: <Map<String, Object?>>[
          entry(date: monday, isRecitation: true),
          entry(date: tuesday.add(const Duration(days: 1)), isRecitation: true),
        ],
      );

      expect(data.dated, hasLength(2));
      final DatedLesson past = data.dated.first;
      final DatedLesson ahead = data.dated.last;
      expect(past.date, monday);
      expect(
        past.isRecitation,
        isFalse,
        reason: 'Monday is over; what the student was shown on Monday stands',
      );
      expect(
        ahead.isRecitation,
        isTrue,
        reason: 'and Wednesday takes the flag',
      );
    },
  );

  test('a room moved on a day that is over is not moved', () async {
    final TimetableData data = await syncTwice(
      before: <Map<String, Object?>>[entry(date: monday)],
      after: <Map<String, Object?>>[entry(date: monday, room: '311')],
    );
    expect(data.dated.single.room, '404 CS 2');
  });

  test('but the register for it still arrives', () async {
    final TimetableData data = await syncTwice(
      before: <Map<String, Object?>>[entry(date: monday)],
      after: <Map<String, Object?>>[
        entry(date: monday, room: '311', status: 'absent'),
      ],
    );
    expect(data.dated.single.status, AttendanceStatus.absent);
    expect(data.dated.single.room, '404 CS 2');
  });

  test(
    'a subject the portal stops sending keeps its card and its absence',
    () async {
      // The reply carries no `attendance_summary` at all, so every subject on
      // the Courses screen is counted off the register the app holds. Counting
      // that off the reply rather than off the timetable the sync produced
      // dropped the subject the moment the portal stopped mentioning it —
      // while the absence went on showing in the list beside it.
      final TimetableData data = await syncTwice(
        before: <Map<String, Object?>>[entry(date: monday, status: 'absent')],
        after: const <Map<String, Object?>>[],
      );

      expect(data.dated, hasLength(1), reason: 'the day it happened on stands');
      expect(absencesInOrder(data.dated), hasLength(1));
      expect(data.subjects.map((CourseAttendance c) => c.courseCode), <String>[
        'SS 207',
      ], reason: 'and the subject it belongs to is still a subject');
      expect(data.subjects.single.absent, 1);
    },
  );
}
