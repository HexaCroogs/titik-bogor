import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' hide RouteData;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/map/map_providers.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/google_maps.dart';
import '../../../core/utils/url_opener.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_segmented.dart';
import '../../cafes/data/cafe_models.dart';
import '../../cafes/presentation/cafe_map_providers.dart';
import '../../location/presentation/location_controller.dart';
import '../data/route_models.dart';
import 'directions_providers.dart';

/// The route from the user to a cafe, drawn on the map. [id] is null if the
/// address was malformed.
class DirectionsScreen extends ConsumerStatefulWidget {
  const DirectionsScreen({super.key, required this.id});

  final int? id;

  @override
  ConsumerState<DirectionsScreen> createState() => _DirectionsScreenState();
}

class _DirectionsScreenState extends ConsumerState<DirectionsScreen> {
  final _controller = MapController();
  RouteMode _mode = RouteMode.walking;
  bool _mapReady = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Zooms and moves the camera so the whole route is visible.
  void _fit(List<LatLng> points) {
    if (!_mapReady || points.length < 2) return;

    _controller.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(48),
        maxZoom: 17,
      ),
    );
  }

  Future<void> _openGoogleMaps(CafeDetail cafe) async {
    final uri = googleMapsDirections(
      latitude: cafe.latitude,
      longitude: cafe.longitude,
      mode: _mode.name,
    );

    if (!await ref.read(urlOpenerProvider)(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.cannotOpen)),
      );
    }
  }

  Future<void> _openCredit() {
    return launchUrl(
      Uri.parse(AppConfig.tileAttributionUrl),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id;

    return Scaffold(
      appBar: AppHeader(
        title: AppStrings.routeTitle,
        onBack: () => context.canPop() ? context.pop() : context.go('/'),
      ),
      body: id == null
          ? const _Message(text: AppStrings.emptyTitle)
          : ref.watch(cafeDetailProvider(id)).when(
                data: _content,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) {
                  if (error is ApiError && error.code == 'NOT_FOUND') {
                    return const _Message(text: AppStrings.emptyTitle);
                  }

                  return _Message(
                    text: AppStrings.loadError,
                    onRetry: () => ref.invalidate(cafeDetailProvider(id)),
                  );
                },
              ),
    );
  }

  Widget _content(CafeDetail cafe) {
    final location = ref.watch(locationControllerProvider);
    final destination = LatLng(cafe.latitude, cafe.longitude);
    final origin = location is LocationReady
        ? LatLng(location.location.latitude, location.location.longitude)
        : null;

    AsyncValue<RouteData>? route;
    RouteKey? key;

    if (origin != null) {
      key = (
        cafeId: cafe.id,
        mode: _mode,
        latitude: _round(origin.latitude),
        longitude: _round(origin.longitude),
      );
      route = ref.watch(routeProvider(key));

      // Whenever a route arrives (first load, or a different travel mode),
      // fit the camera to the start, the destination and the whole line.
      ref.listen<AsyncValue<RouteData>>(routeProvider(key), (_, next) {
        final data = next.value;
        if (data != null) _fit([origin, destination, ...data.points]);
      });
    }

    final data = route?.value;

    return Column(
      children: [
        Expanded(
          child: FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: destination,
              initialZoom: 15,
              minZoom: 9,
              maxZoom: 18,
              onMapReady: () {
                _mapReady = true;
                if (data != null && origin != null) {
                  _fit([origin, destination, ...data.points]);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: AppConfig.tileUrlTemplate,
                userAgentPackageName: AppConfig.applicationId,
                tileProvider: ref.watch(tileProviderProvider),
              ),
              if (data != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: data.points,
                      strokeWidth: 5,
                      color: AppColors.rust,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: destination,
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: const Center(
                      child: Text('\u{1F4CD}', style: TextStyle(fontSize: 32)),
                    ),
                  ),
                  if (origin != null)
                    Marker(
                      point: origin,
                      width: 22,
                      height: 22,
                      child: const _UserDot(),
                    ),
                ],
              ),
              SimpleAttributionWidget(
                source: Text(AppConfig.tileAttribution),
                onTap: _openCredit,
              ),
            ],
          ),
        ),
        _Panel(
          cafe: cafe,
          mode: _mode,
          hasLocation: origin != null,
          route: route,
          onModeChanged: (mode) => setState(() => _mode = mode),
          onAllowLocation: () => ref.read(locationControllerProvider.notifier).request(),
          onRetry: key == null ? null : () => ref.invalidate(routeProvider(key!)),
          onGoogleMaps: () => _openGoogleMaps(cafe),
        ),
      ],
    );
  }

  /// About 1 m of precision, so small GPS jitter does not ask for a new route.
  double _round(double value) => (value * 100000).round() / 100000;
}

/// The card under the map: travel mode, time, distance and the actions.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.cafe,
    required this.mode,
    required this.hasLocation,
    required this.route,
    required this.onModeChanged,
    required this.onAllowLocation,
    required this.onRetry,
    required this.onGoogleMaps,
  });

  final CafeDetail cafe;
  final RouteMode mode;
  final bool hasLocation;
  final AsyncValue<RouteData>? route;
  final ValueChanged<RouteMode> onModeChanged;
  final VoidCallback onAllowLocation;
  final VoidCallback? onRetry;
  final VoidCallback onGoogleMaps;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.98),
        border: const Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(cafe.name, style: textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              AppSegmented(
                labels: const [AppStrings.modeWalking, AppStrings.modeDriving],
                index: mode.index,
                onChanged: (index) => onModeChanged(RouteMode.values[index]),
              ),
              _status(context),
              AppButton(
                key: const Key('google-maps'),
                label: AppStrings.openInGoogleMaps,
                ghost: true,
                onPressed: onGoogleMaps,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _status(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (!hasLocation) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(AppStrings.routeNeedsLocation, style: textTheme.bodyMedium),
          AppButton(
            key: const Key('allow-location'),
            label: AppStrings.allowLocation,
            onPressed: onAllowLocation,
          ),
        ],
      );
    }

    return route!.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _failure(context, error),
      data: (data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Row(
            children: [
              Expanded(child: _Stat(value: formatDuration(data.durationS), label: '')),
              Expanded(child: _Stat(value: formatDistance(data.distanceM), label: '')),
            ],
          ),
          Text(data.attribution, textAlign: TextAlign.center, style: textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _failure(BuildContext context, Object error) {
    final textTheme = Theme.of(context).textTheme;
    final code = error is ApiError ? error.code : null;

    final message = switch (code) {
      'ROUTE_TOO_FAR' => AppStrings.routeTooFar,
      'ROUTE_NOT_FOUND' => AppStrings.routeNotFound,
      _ => AppStrings.routeUnavailable,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(message, style: textTheme.bodyMedium?.copyWith(color: AppColors.red)),
        if (code == 'ROUTE_TOO_FAR' && mode == RouteMode.walking)
          AppButton(
            key: const Key('switch-driving'),
            label: AppStrings.switchToDriving,
            onPressed: () => onModeChanged(RouteMode.driving),
          )
        else if (code != 'ROUTE_NOT_FOUND' && onRetry != null)
          AppButton(
            key: const Key('route-retry'),
            label: AppStrings.tryAgain,
            onPressed: onRetry,
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        if (label.isNotEmpty) Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            if (onRetry != null)
              AppButton(key: const Key('route-screen-retry'), label: AppStrings.tryAgain, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

/// The blue dot that marks where the user is.
class _UserDot extends StatelessWidget {
  const _UserDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2F7CF6),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 4)],
      ),
    );
  }
}
