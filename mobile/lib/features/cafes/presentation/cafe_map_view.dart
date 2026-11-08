import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/map/map_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../location/presentation/location_controller.dart';
import '../data/cafe_models.dart';
import 'cafe_map_providers.dart';
import 'widgets/cafe_card.dart';

const _bogorCenter = LatLng(-6.5950, 106.7942);

/// The "Peta" tab: every matching cafe as a pin, and the tapped cafe's card below.
class CafeMapView extends ConsumerStatefulWidget {
  const CafeMapView({super.key});

  @override
  ConsumerState<CafeMapView> createState() => _CafeMapViewState();
}

class _CafeMapViewState extends ConsumerState<CafeMapView> {
  final _controller = MapController();
  int? _selectedId;
  bool _mapReady = false;

  /// Identifies the set of results the camera was last fitted to.
  String? _fittedKey;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openCredit() {
    return launchUrl(
      Uri.parse(AppConfig.tileAttributionUrl),
      mode: LaunchMode.externalApplication,
    );
  }

  /// Moves and zooms the camera so every pin is visible.
  void _fitTo(List<CafeMarker> pins) {
    if (!_mapReady || pins.isEmpty) return;

    _controller.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([
          for (final pin in pins) LatLng(pin.latitude, pin.longitude),
        ]),
        padding: const EdgeInsets.all(48),
        // A single result should not zoom in absurdly far.
        maxZoom: 16,
      ),
    );
  }

  /// Fits the camera once for each distinct set of results. Panning or zooming
  /// by hand never changes the results, so it never triggers a refit.
  void _fitIfChanged(AsyncValue<List<CafeMarker>> markers) {
    final pins = markers.value;

    if (!_mapReady || pins == null || markers.isLoading) return;

    final key = pins.map((pin) => pin.id).join(',');

    if (key == _fittedKey) return;

    _fittedKey = key;
    _fitTo(pins);
  }

  Marker _pin(CafeMarker pin) {
    final selected = pin.id == _selectedId;

    return Marker(
      point: LatLng(pin.latitude, pin.longitude),
      width: 36,
      height: 36,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        key: Key('pin-${pin.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedId = pin.id),
        child: AnimatedScale(
          scale: selected ? 1.4 : 1,
          alignment: Alignment.bottomCenter,
          duration: const Duration(milliseconds: 200),
          child: const Center(
            child: Text('\u{1F4CD}', style: TextStyle(fontSize: 26)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<CafeMarker>>>(
      cafeMarkersProvider,
      (_, next) => _fitIfChanged(next),
    );

    final markers = ref.watch(cafeMarkersProvider);
    final user = ref.watch(
      locationControllerProvider.select((s) => s is LocationReady ? s.location : null),
    );
    final userPoint = user == null ? null : LatLng(user.latitude, user.longitude);
    final pins = markers.value ?? const <CafeMarker>[];

    // The selected pin is drawn last, so it sits on top of its neighbours.
    final ordered = [...pins]
      ..sort((a, b) => (a.id == _selectedId ? 1 : 0).compareTo(b.id == _selectedId ? 1 : 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Container(
          height: 330,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            children: [
              FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: userPoint ?? _bogorCenter,
                  initialZoom: 13,
                  minZoom: 9,
                  maxZoom: 18,
                  onMapReady: () {
                    _mapReady = true;
                    _fitIfChanged(ref.read(cafeMarkersProvider));
                  },
                  onTap: (_, _) => setState(() => _selectedId = null),
                ),
                children: [
                  TileLayer(
                    urlTemplate: AppConfig.tileUrlTemplate,
                    userAgentPackageName: AppConfig.applicationId,
                    tileProvider: ref.watch(tileProviderProvider),
                  ),
                  MarkerLayer(markers: [for (final pin in ordered) _pin(pin)]),
                  if (userPoint != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: userPoint,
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
              if (markers.isLoading)
                const Align(
                  alignment: Alignment.topCenter,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (markers.hasError && !markers.isLoading)
                Center(
                  child: _MapNote(
                    message: AppStrings.loadError,
                    action: AppButton(
                      key: const Key('map-retry'),
                      label: AppStrings.tryAgain,
                      onPressed: () => ref.invalidate(cafeMarkersProvider),
                    ),
                  ),
                ),
              if (markers.hasValue && !markers.isLoading && pins.isEmpty)
                const Center(child: _MapNote(message: AppStrings.emptyTitle)),
              Positioned(
                top: 8,
                right: 8,
                child: Column(
                  spacing: 8,
                  children: [
                    if (pins.isNotEmpty)
                      _MapButton(
                        key: const Key('fit-results'),
                        icon: Icons.zoom_out_map,
                        label: AppStrings.showAllResults,
                        onTap: () => _fitTo(pins),
                      ),
                    if (userPoint != null)
                      _MapButton(
                        key: const Key('recenter'),
                        icon: Icons.my_location,
                        label: AppStrings.myLocation,
                        onTap: () => _controller.move(userPoint, 15),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _selectedId == null
              ? const SizedBox.shrink(key: ValueKey('no-selection'))
              : _SelectedCafe(key: ValueKey('selected-$_selectedId'), id: _selectedId!),
        ),
      ],
    );
  }
}

class _SelectedCafe extends ConsumerWidget {
  const _SelectedCafe({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(cafeDetailProvider(id));

    return detail.when(
      data: (cafe) => KeyedSubtree(
        key: const Key('selected-card'),
        child: CafeCard(cafe: cafe, onTap: () => context.push('/cafes/${cafe.id}')),
      ),
      loading: () => const Card(
        child: SizedBox(height: 108, child: Center(child: CircularProgressIndicator())),
      ),
      error: (error, _) => const Card(
        child: Padding(padding: EdgeInsets.all(16), child: Text(AppStrings.loadError)),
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

/// A small message floating on the map.
class _MapNote extends StatelessWidget {
  const _MapNote({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.95),
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Text(message, textAlign: TextAlign.center),
          ?action,
        ],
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
