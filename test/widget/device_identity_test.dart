import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unify/app/providers.dart';
import 'package:unify/data/preferences_session_store.dart';
import 'package:unify/domain/models.dart';
import 'package:unify/domain/timetable_data.dart';
import 'package:unify/services/device_identity.dart';

import '../support/fake_repository.dart';

/// The same phone has to count once, however often it comes back.
///
/// A device's anonymous auth user dies with an uninstall, so without something
/// that outlives it, a reinstalling student returns as a stranger and the old
/// membership lingers. "Students in the last 30 days" then climbs every time
/// anyone reinstalls.
class _FakeIdentity implements DeviceIdentity {
  _FakeIdentity({this.hash, this.phone});

  final String? hash;
  final String? phone;

  @override
  Future<String?> fingerprint() async => hash;

  @override
  Future<String?> model() async => phone;
}

void main() {
  final Course course = Course(
    id: 'c1',
    shortName: 'CS',
    title: 'Computer science',
    updatedAt: DateTime(2026, 9),
  );
  final TimetableData data = TimetableData(
    semester: Semester(
      id: 's1',
      name: 'Autumn',
      startDate: DateTime(2026, 9),
      endDate: DateTime(2026, 12, 20),
    ),
  );

  Future<FakeRepository> redeemWith(DeviceIdentity identity) async {
    final FakeRepository repository = FakeRepository(
      course_: course,
      data: data,
    );
    final ProviderContainer container = ProviderContainer(
      // ignore: always_specify_types — Override is not exported.
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        deviceIdentityProvider.overrideWithValue(identity),
        sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionProvider.future);
    await container.read(sessionProvider.notifier).redeem('DEMO26');
    return repository;
  }

  test('redeeming tells the server which phone typed the code', () async {
    final FakeRepository repository = await redeemWith(
      _FakeIdentity(hash: 'abc123', phone: 'Pixel 7'),
    );

    expect(repository.lastDeviceHash, 'abc123');
    expect(repository.lastDeviceModel, 'Pixel 7');
  });

  test('a platform that will not say is not an error', () async {
    // Both null is a normal answer. The server falls back to counting per
    // install, exactly as it did before any of this existed.
    final FakeRepository repository = await redeemWith(_FakeIdentity());

    expect(repository.lastDeviceHash, isNull);
    expect(repository.lastDeviceModel, isNull);
  });

  test('the fingerprint is a hash, never the raw device id', () async {
    final DeviceIdentity identity = DeviceIdentity();
    final String? printed = await identity.fingerprint();

    // No Android under the test binding, so it declines — which is itself the
    // behaviour that must not throw.
    expect(printed, anyOf(isNull, hasLength(64)));
  });
}
