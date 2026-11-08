import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/location/presentation/location_controller.dart';

import '../../helpers/fakes.dart';

ProviderContainer makeContainer(FakeLocationService service) {
  final container = ProviderContainer(
    overrides: [locationServiceProvider.overrideWithValue(service)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('starts idle', () {
    final container = makeContainer(FakeLocationService());

    expect(container.read(locationControllerProvider), isA<LocationIdle>());
  });

  test('requesting permission reads the position', () async {
    final service = FakeLocationService();
    final container = makeContainer(service);

    await container.read(locationControllerProvider.notifier).request();

    final state = container.read(locationControllerProvider);
    expect(state, isA<LocationReady>());
    expect((state as LocationReady).location.latitude, -6.5950);
    expect(service.requestCalls, 1);
  });

  test('a denied permission is reported and no position is read', () async {
    final service = FakeLocationService(currentStatus: LocationStatus.denied);
    final container = makeContainer(service);

    await container.read(locationControllerProvider.notifier).request();

    final state = container.read(locationControllerProvider);
    expect(state, isA<LocationUnavailable>());
    expect((state as LocationUnavailable).reason, LocationStatus.denied);
    expect(service.readCalls, 0);
  });

  test('a permanently denied permission is reported', () async {
    final container = makeContainer(
      FakeLocationService(currentStatus: LocationStatus.deniedForever),
    );

    await container.read(locationControllerProvider.notifier).request();

    final state = container.read(locationControllerProvider) as LocationUnavailable;
    expect(state.reason, LocationStatus.deniedForever);
  });

  test('a switched-off location service is reported', () async {
    final container = makeContainer(
      FakeLocationService(currentStatus: LocationStatus.serviceDisabled),
    );

    await container.read(locationControllerProvider.notifier).request();

    final state = container.read(locationControllerProvider) as LocationUnavailable;
    expect(state.reason, LocationStatus.serviceDisabled);
  });

  test('a failed reading is reported with its message', () async {
    final container = makeContainer(
      FakeLocationService(failure: const LocationException('timeout')),
    );

    await container.read(locationControllerProvider.notifier).request();

    final state = container.read(locationControllerProvider);
    expect(state, isA<LocationFailed>());
    expect((state as LocationFailed).message, 'timeout');
  });

  test('restore never shows the permission prompt', () async {
    final service = FakeLocationService(currentStatus: LocationStatus.denied);
    final container = makeContainer(service);

    await container.read(locationControllerProvider.notifier).restore();

    expect(container.read(locationControllerProvider), isA<LocationIdle>());
    expect(service.requestCalls, 0);
  });

  test('restore reads the position when permission was already granted', () async {
    final service = FakeLocationService();
    final container = makeContainer(service);

    await container.read(locationControllerProvider.notifier).restore();

    expect(container.read(locationControllerProvider), isA<LocationReady>());
    expect(service.requestCalls, 0);
  });

  test('restore reports a permanently denied permission', () async {
    final container = makeContainer(
      FakeLocationService(currentStatus: LocationStatus.deniedForever),
    );

    await container.read(locationControllerProvider.notifier).restore();

    expect(container.read(locationControllerProvider), isA<LocationUnavailable>());
  });

  test('refresh takes a new reading', () async {
    final service = FakeLocationService();
    final container = makeContainer(service);
    final controller = container.read(locationControllerProvider.notifier);

    await controller.request();
    await controller.refresh();

    expect(service.readCalls, 2);
  });

  test('browsing accepts a remembered position', () async {
    final service = FakeLocationService();
    final container = makeContainer(service);

    await container.read(locationControllerProvider.notifier).request();

    expect(service.lastAllowCached, isTrue);
  });

  test('switching the phone location on makes the app read the position', () async {
    final service = FakeLocationService(currentStatus: LocationStatus.serviceDisabled);
    final container = makeContainer(service);

    await container.read(locationControllerProvider.notifier).restore();
    expect(container.read(locationControllerProvider), isA<LocationUnavailable>());

    // The user turns GPS on in the phone's quick settings.
    service.currentStatus = LocationStatus.granted;
    service.emitServiceChange(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(container.read(locationControllerProvider), isA<LocationReady>());
  });

  test('switching the phone location off is noticed', () async {
    final service = FakeLocationService();
    final container = makeContainer(service);

    await container.read(locationControllerProvider.notifier).request();
    expect(container.read(locationControllerProvider), isA<LocationReady>());

    service.emitServiceChange(false);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final state = container.read(locationControllerProvider) as LocationUnavailable;
    expect(state.reason, LocationStatus.serviceDisabled);
  });
}
