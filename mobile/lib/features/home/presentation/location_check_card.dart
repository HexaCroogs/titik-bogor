import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../cafes/data/nearby_cafes_provider.dart';
import '../../location/data/location_service.dart';
import '../../location/presentation/location_controller.dart';

/// TEMPORARY: checks the location permission and the cafe API on a real device.
class LocationCheckCard extends ConsumerWidget {
  const LocationCheckCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationControllerProvider);
    final nearby = ref.watch(nearbyCafesProvider);
    final service = ref.read(locationServiceProvider);
    final textTheme = Theme.of(context).textTheme;

    final lines = <String>[];
    Widget? extraButton;

    switch (state) {
      case LocationIdle():
        lines.add('Lokasi belum dicek.');
      case LocationLoading():
        lines.add('Mencari lokasimu…');
      case LocationReady(:final location):
        lines.add(
          'Lokasi: ${location.latitude.toStringAsFixed(5)}, '
          '${location.longitude.toStringAsFixed(5)} '
          '(±${location.accuracyMeters.round()} m)',
        );
        nearby.when(
          loading: () => lines.add('Memuat tempat terdekat…'),
          error: (error, _) => lines.add(
            'API gagal: ${error is ApiError ? error.message : error}',
          ),
          data: (cafes) {
            lines.add('Tempat dalam 3 km: ${cafes.length}');
            for (final cafe in cafes.take(3)) {
              lines.add('• ${cafe.name} (${formatDistance(cafe.distanceM ?? 0)})');
            }
          },
        );
      case LocationUnavailable(:final reason):
        switch (reason) {
          case LocationStatus.denied:
            lines.add('Izin lokasi ditolak.');
          case LocationStatus.deniedForever:
            lines.add('Izin lokasi ditolak permanen.');
            extraButton = AppButton(
              key: const Key('open-app-settings'),
              label: 'Buka pengaturan aplikasi',
              ghost: true,
              onPressed: service.openAppSettings,
            );
          case LocationStatus.serviceDisabled:
            lines.add('Layanan lokasi di ponsel mati.');
            extraButton = AppButton(
              key: const Key('open-location-settings'),
              label: 'Nyalakan lokasi',
              ghost: true,
              onPressed: service.openLocationSettings,
            );
          case LocationStatus.granted:
            break;
        }
      case LocationFailed(:final message):
        lines.add(message);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text('Uji lokasi dan API (sementara)', style: textTheme.titleMedium),
            for (final line in lines) Text(line, style: textTheme.bodyMedium),
            AppButton(
              key: const Key('check-location'),
              label: 'Cek lokasi',
              loading: state is LocationLoading,
              onPressed: () => ref.read(locationControllerProvider.notifier).request(),
            ),
            ?extraButton,
          ],
        ),
      ),
    );
  }
}
