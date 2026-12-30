// ============================================================================
// ASPIRA — Komponen Mini-Map Pemilih Lokasi Reusable (Google Maps Satelit)
// ----------------------------------------------------------------------------
// Dipakai ulang oleh Formulir Lapor Langkah 3 (`lapor_page.dart`).
// Selaras desain FigCraft `03 · Layar Warga — Peta` dan RANCANGAN.md §13, §15.
// ============================================================================

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/area_bounds.dart';
import 'map_style.dart';

class LocationPickerMap extends StatefulWidget {
  const LocationPickerMap({
    required this.initialLatitude,
    required this.initialLongitude,
    required this.onChanged,
    this.userLocation,
    this.onLocateMe,
    this.tileProvider,
    super.key,
  });

  final double initialLatitude;
  final double initialLongitude;
  final void Function(double latitude, double longitude) onChanged;
  final LatLng? userLocation;
  final VoidCallback? onLocateMe;
  final TileProvider? tileProvider;

  @override
  State<LocationPickerMap> createState() => _LocationPickerMapState();
}

class _LocationPickerMapState extends State<LocationPickerMap> {
  late final MapController _mapController;
  late LatLng _selected;
  AspiraMapLayer _layer = AspiraMapLayer.satellite;
  double _zoom = 16.0;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selected = LatLng(widget.initialLatitude, widget.initialLongitude);
  }

  @override
  void didUpdateWidget(covariant LocationPickerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialLatitude != widget.initialLatitude ||
        oldWidget.initialLongitude != widget.initialLongitude) {
      final updated = LatLng(widget.initialLatitude, widget.initialLongitude);
      setState(() => _selected = updated);
      if (_mapReady) {
        _mapController.move(updated, _zoom);
      }
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _selectPoint(LatLng point) {
    setState(() => _selected = point);
    widget.onChanged(point.latitude, point.longitude);
  }

  void _moveCamera(LatLng center, double zoom) {
    if (!_mapReady) return;
    _mapController.move(center, zoom);
    setState(() => _zoom = zoom);
  }

  void _nudge(double dLat, double dLng) {
    final next = LatLng(_selected.latitude + dLat, _selected.longitude + dLng);
    _selectPoint(next);
    _moveCamera(next, _zoom);
  }

  void _locateOrRecenter() {
    if (widget.onLocateMe != null) {
      widget.onLocateMe!();
      return;
    }
    _moveCamera(widget.userLocation ?? _selected, 16.0);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final insideArea = isInsideSimulationArea(
      _selected.latitude,
      _selected.longitude,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 260,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: insideArea ? tokens.glassBorder : tokens.destructive,
              width: 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _selected,
                  initialZoom: _zoom,
                  minZoom: 12,
                  maxZoom: 19,
                  onMapReady: () => _mapReady = true,
                  onTap: (_, point) => _selectPoint(point),
                  onPositionChanged: (camera, _) => _zoom = camera.zoom,
                ),
                children: [
                  ...buildAspiraMapTileLayers(
                    layer: _layer,
                    tileProvider: widget.tileProvider,
                  ),
                  MarkerLayer(
                    markers: [
                      if (widget.userLocation != null)
                        Marker(
                          point: widget.userLocation!,
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          child: const MapUserLocationDot(),
                        ),
                      Marker(
                        point: _selected,
                        width: 48,
                        height: 52,
                        alignment: Alignment.topCenter,
                        child: Semantics(
                          label: 'Pin lokasi laporan terpilih',
                          child: GoogleMapsTeardropPin(
                            color: insideArea
                                ? tokens.accent
                                : tokens.destructive,
                            icon: Icons.place_rounded,
                            selected: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                top: 10,
                left: 10,
                right: 68,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceCard.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: tokens.glassBorder),
                      ),
                      child: Text(
                        'Ketuk peta untuk geser pin',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MapFloatingControlButton(
                      icon: Icons.layers_rounded,
                      tooltip: 'Ganti lapisan peta (${_layer.label})',
                      active: _layer == AspiraMapLayer.standard,
                      onPressed: () => setState(() => _layer = _layer.toggled),
                    ),
                    const SizedBox(height: 6),
                    MapFloatingControlButton(
                      icon: Icons.my_location_rounded,
                      tooltip: 'Pusatkan ke lokasi saya',
                      onPressed: _locateOrRecenter,
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MapFloatingControlButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Perbesar peta',
                      onPressed: () {
                        final nextZoom = (_zoom + 1).clamp(12.0, 19.0);
                        _moveCamera(_selected, nextZoom);
                      },
                    ),
                    const SizedBox(height: 6),
                    MapFloatingControlButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'Perkecil peta',
                      onPressed: () {
                        final nextZoom = (_zoom - 1).clamp(12.0, 19.0);
                        _moveCamera(_selected, nextZoom);
                      },
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 10,
                right: 66,
                bottom: 10,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MapAttributionPill(layer: _layer),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                'Lapisan: ${_layer.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _nudge(0.0002, 0.0002),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.open_with_rounded, size: 16),
              label: const Text('Geser halus'),
            ),
          ],
        ),
      ],
    );
  }
}
