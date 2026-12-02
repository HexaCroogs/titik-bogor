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
import '../../cafes/presentation/widgets/cafe_pin.dart';
import '../../location/data/location_service.dart';
import '../../location/presentation/location_controller.dart';
import '../data/route_models.dart';
import 'directions_providers.dart';
import 'navigation_controller.dart';

/// The route from the user to a cafe, drawn on the map, with live following.
/// [id] is null if the address was malformed.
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

  /// Live mode: the dot moves and the route counts down.
  bool _live = false;

  /// In live mode, whether the camera follows the user. Dragging the map turns it off.
  bool _following = true;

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

  void _startLive(CafeDetail cafe, RouteData route, UserLocation? position) {
    ref.read(navigationControllerProvider.notifier).start(
          route: route,
          cafeId: cafe.id,
          destination: LatLng(cafe.latitude, cafe.longitude),
          position: position,
        );

    setState(() {
      _live = true;
      _following = true;
    });

    if (position != null && _mapReady) {
      _controller.move(LatLng(position.latitude, position.longitude), 17);
    }
  }

  void _stopLive(List<LatLng> overview) {
    ref.read(navigationControllerProvider.notifier).stop();
    setState(() => _live = false);
    _fit(overview);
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
    final live = ref.watch(navigationControllerProvider);
    final destination = LatLng(cafe.latitude, cafe.longitude);

    // Where the route starts: the position when this screen opened.
    final located = location is LocationReady ? location.location : null;
    final routeOrigin = located == null ? null : LatLng(located.latitude, located.longitude);

    // While live, the blue dot follows the position stream instead.
    final livePosition = live.active ? live.position : null;
    final dot = livePosition != null
        ? LatLng(livePosition.latitude, livePosition.longitude)
        : routeOrigin;

    AsyncValue<RouteData>? route;
    RouteKey? key;

    if (routeOrigin != null) {
      key = (
        cafeId: cafe.id,
        mode: _mode,
        latitude: _round(routeOrigin.latitude),
        longitude: _round(routeOrigin.longitude),
      );
      route = ref.watch(routeProvider(key));

      // Whenever a route arrives (first load, or a different travel mode),
      // fit the camera to the start, the destination and the whole line.
      ref.listen<AsyncValue<RouteData>>(routeProvider(key), (_, next) {
        final data = next.value;
        if (data != null && !_live) _fit([routeOrigin, destination, ...data.points]);
      });
    }

    // In live mode the camera follows each new position.
    ref.listen<NavigationState>(navigationControllerProvider, (_, next) {
      final position = next.position;

      if (_live && _following && _mapReady && position != null) {
        _controller.move(
          LatLng(position.latitude, position.longitude),
          _controller.camera.zoom,
        );
      }
    });

    final data = route?.value;
    final drawn = live.active ? live.points : data?.points;
    final overview = [?routeOrigin, destination, ...?data?.points];

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: destination,
                  initialZoom: 15,
                  minZoom: 9,
                  maxZoom: 18,
                  onMapReady: () {
                    _mapReady = true;
                    if (data != null && routeOrigin != null && !_live) _fit(overview);
                  },
                  onPositionChanged: (camera, hasGesture) {
                    // The user took over the map: stop following until they ask again.
                    if (hasGesture && _live && _following) {
                      setState(() => _following = false);
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: AppConfig.tileUrlTemplate,
                    userAgentPackageName: AppConfig.applicationId,
                    tileProvider: ref.watch(tileProviderProvider),
                  ),
                  if (drawn != null && drawn.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: drawn,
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
                        width: CafePins.width,
                        height: CafePins.height,
                        alignment: CafePins.markerAlignment,
                        child: CafePin(slug: cafe.category.slug, label: cafe.name),
                      ),
                      if (dot != null)
                        Marker(
                          point: dot,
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
              if (_live && !_following && dot != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: _MapButton(
                    key: const Key('recenter'),
                    icon: Icons.my_location,
                    label: AppStrings.myLocation,
                    onTap: () {
                      setState(() => _following = true);
                      _controller.move(
                        dot,
                        _controller.camera.zoom < 17 ? 17 : _controller.camera.zoom,
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        _Panel(
          cafe: cafe,
          mode: _mode,
          hasLocation: routeOrigin != null,
          route: route,
          live: live,
          liveOn: _live,
          onModeChanged: (mode) => setState(() => _mode = mode),
          onAllowLocation: () => ref.read(locationControllerProvider.notifier).request(),
          onRetry: key == null ? null : () => ref.invalidate(routeProvider(key!)),
          onStart: data == null ? null : () => _startLive(cafe, data, located),
          onStop: () => _stopLive(overview),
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
    required this.live,
    required this.liveOn,
    required this.onModeChanged,
    required this.onAllowLocation,
    required this.onRetry,
    required this.onStart,
    required this.onStop,
    required this.onGoogleMaps,
  });

  final CafeDetail cafe;
  final RouteMode mode;
  final bool hasLocation;
  final AsyncValue<RouteData>? route;
  final NavigationState live;
  final bool liveOn;
  final ValueChanged<RouteMode> onModeChanged;
  final VoidCallback onAllowLocation;
  final VoidCallback? onRetry;
  final VoidCallback? onStart;
  final VoidCallback onStop;
  final VoidCallback onGoogleMaps;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final attribution = route?.value?.attribution;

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
              Text(
                cafe.name,
                style: textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // The travel mode cannot change while following.
              IgnorePointer(
                ignoring: liveOn,
                child: Opacity(
                  opacity: liveOn ? 0.5 : 1,
                  child: AppSegmented(
                    labels: const [AppStrings.modeWalking, AppStrings.modeDriving],
                    index: mode.index,
                    onChanged: (index) => onModeChanged(RouteMode.values[index]),
                  ),
                ),
              ),
              _status(context),
              if (liveOn)
                AppButton(
                  key: const Key('stop-live'),
                  label: AppStrings.stopNavigation,
                  onPressed: onStop,
                )
              else if (onStart != null)
                AppButton(
                  key: const Key('start-live'),
                  label: AppStrings.start,
                  onPressed: onStart,
                ),
              AppButton(
                key: const Key('google-maps'),
                label: AppStrings.openInGoogleMaps,
                ghost: true,
                onPressed: onGoogleMaps,
              ),
              if (attribution != null)
                Text(attribution, textAlign: TextAlign.center, style: textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  Widget _status(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (liveOn) return _liveStatus(context);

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
      data: (data) => Row(
        children: [
          Expanded(child: _Stat(value: formatDuration(data.durationS))),
          Expanded(child: _Stat(value: formatDistance(data.distanceM))),
        ],
      ),
    );
  }

  Widget _liveStatus(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (live.arrived) {
      return Text(
        AppStrings.arrived,
        textAlign: TextAlign.center,
        style: textTheme.titleMedium,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Row(
          children: [
            Expanded(child: _Stat(value: formatDuration(live.remainingS))),
            Expanded(child: _Stat(value: formatDistance(live.remainingM.round()))),
          ],
        ),
        if (live.rerouting)
          Text(AppStrings.rerouting, textAlign: TextAlign.center, style: textTheme.bodySmall)
        else if (live.offRoute)
          Text(
            AppStrings.offRoute,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: AppColors.red),
          ),
      ],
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
  const _Stat({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        value,
        style: const TextStyle(
          fontFamily: 'Fraunces',
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

/// A round button floating on the map.
class _MapButton extends StatelessWidget {
  const _MapButton({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: AppColors.ink, semanticLabel: label),
        ),
      ),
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
              AppButton(
                key: const Key('route-screen-retry'),
                label: AppStrings.tryAgain,
                onPressed: onRetry,
              ),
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
