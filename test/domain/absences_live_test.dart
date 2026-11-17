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

/// The absence figure, against a portal whose answer changes.
///
/// The number the dean's office uses comes from `GET profile/`, and that call
/// is asked for a few times a day rather than beside every schedule, to keep
/// the ordinary sync at one request. The absence figure is the one thing on
/// that reply that moves inside a day — it moves the moment a teacher opens a
/// register — so the two halves have to be true at once:
///
/// * a student who pulls to refresh gets the server's figure, now;
/// * a student who switches apps forty times in a lecture does not send forty
///   extra requests to find out something that has not changed.
void main() {
  /// A portal that reports [absences] on `profile/` and counts what it is
  /// asked for.
  ({
    PortalRepository repository,
    Map<String, int> calls,
    void Function(int) markAbsent,
    void Function(Duration) pass,
  })
  portal({required int absences}) {
    final Map<String, int> calls = <String, int>{};
    DateTime now = DateTime(2026, 11, 17, 9);
    int onServer = absences;

    const Map<String, String> json = <String, String>{
      'content-type': 'application/json',
    };

    final String schedule = jsonEncode(<String, Object?>{
      'date_range': <String, Object?>{
        'first': '2026-09-01',
        'last': '2026-12-25',
      },
      'active_semester_id': 17,
      'entries': const <Object?>[],
      'attendance_summary': const <Object?>[],
      'no_data': false,
    });

    final MockClient client = MockClient((http.Request request) async {
      final String path = request.url.pathSegments
          .where((String segment) => segment.isNotEmpty)
          .last;
      calls[path] = (calls[path] ?? 0) + 1;
      return switch (path) {
        'login' => http.Response('{"token":"t1"}', 200, headers: json),
        'schedule' => http.Response(schedule, 200, headers: json),
        'profile' => http.Response(
          jsonEncode(<String, Object?>{
            'full_name': 'Sharipov Abubakr',
            'absence_hours': onServer,
          }),
          200,
          headers: json,
        ),
        _ => http.Response('{"detail":"not found"}', 404, headers: json),
      };
    });

    return (
      repository: PortalRepository(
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
        now: () => now,
        missing: InMemoryMissingEndpoints(),
      ),
      calls: calls,
      markAbsent: (int total) => onServer = total,
      pass: (Duration time) => now = now.add(time),
    );
  }

  Future<int?> figureAfter(SyncOutcome outcome) async =>
      (outcome as Synced).snapshot.data.absenceHours;

  test('comes from the portal, not from anything in the app', () async {
    final ({
      PortalRepository repository,
      Map<String, int> calls,
      void Function(int) markAbsent,
      void Function(Duration) pass,
    })
    p = portal(absences: 11);

    expect(await figureAfter(await p.repository.sync()), 11);
  });

  test('moves the moment a student pulls to refresh', () async {
    // The bug as reported: the server's total goes up, the student refreshes,
    // and the app goes on showing the number from before it happened. `force`
    // reached the gate and stopped there, so a pull re-read the whole
    // timetable and deliberately did not re-ask the one call that carries
    // this figure.
    final ({
      PortalRepository repository,
      Map<String, int> calls,
      void Function(int) markAbsent,
      void Function(Duration) pass,
    })
    p = portal(absences: 11);

    expect(await figureAfter(await p.repository.sync()), 11);

    // A teacher opens a register, ten minutes later.
    p.markAbsent(12);
    p.pass(const Duration(minutes: 10));

    expect(
      await figureAfter(await p.repository.sync(force: true)),
      12,
      reason: 'somebody is holding the phone and asking about this number',
    );
    expect(p.calls['profile'], 2);
  });

  test('and keeps moving, pull after pull', () async {
    final ({
      PortalRepository repository,
      Map<String, int> calls,
      void Function(int) markAbsent,
      void Function(Duration) pass,
    })
    p = portal(absences: 11);

    await p.repository.sync();
    for (final int total in <int>[12, 13, 14]) {
      p.markAbsent(total);
      p.pass(SyncPolicy.pullFloor * 2);
      expect(await figureAfter(await p.repository.sync(force: true)), total);
    }
  });

  test('but an ordinary sync still costs exactly one request', () async {
    // The other half. Opening and resuming must not start asking for this
    // twice an hour per phone: the figure is re-read when a student asks for
    // it, and `SyncPolicy.detailsFreshFor` governs the rest.
    final ({
      PortalRepository repository,
      Map<String, int> calls,
      void Function(int) markAbsent,
      void Function(Duration) pass,
    })
    p = portal(absences: 11);

    await p.repository.sync();
    expect(p.calls['profile'], 1, reason: 'the first sync has nothing cached');

    p.pass(SyncPolicy.freshFor + const Duration(minutes: 1));
    await p.repository.sync();

    expect(p.calls['schedule'], 2);
    expect(
      p.calls['profile'],
      1,
      reason: 'a name and a speciality do not change between lectures',
    );
  });

  test('and a figure already shown survives a portal that stops answering', () async {
    // A pull that cannot be answered must not drop the number back to nothing.
    final ({
      PortalRepository repository,
      Map<String, int> calls,
      void Function(int) markAbsent,
      void Function(Duration) pass,
    })
    p = portal(absences: 11);

    await p.repository.sync();
    p.pass(SyncPolicy.pullFloor * 2);

    final TimetableData data =
        ((await p.repository.sync(force: true)) as Synced).snapshot.data;
    expect(data.absenceHours, 11);
  });
}
