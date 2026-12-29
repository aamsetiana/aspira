// ============================================================================
// ASPIRA — Komponen Mini-Map Pemilih Lokasi Reusable (Pemilik: @lesmanafadel, #9)
// ----------------------------------------------------------------------------
// Dipakai ulang oleh Formulir Lapor Langkah 3 (lib/features/reports/presentation/lapor_page.dart).
// Selaras dengan desain FigCraft `03 · Layar Warga — Pratinjau peta lokasi`.
// ============================================================================

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/area_bounds.dart';
import 'warga_glass_ui.dart';

class LocationPickerMap extends StatefulWidget {
  const LocationPickerMap({
    required this.initialLatitude,
    required this.initialLongitude,
    required this.onChanged,
    this.tileProvider,
    super.key,
  });

  final double initialLatitude;
  final double initialLongitude;
  final void Function(double latitude, double longitude) onChanged;
  final TileProvider? tileProvider;

  @override
  State<LocationPickerMap> createState() => _LocationPickerMapState();
}

class _LocationPickerMapState extends State<LocationPickerMap> {
  late final MapController _mapController;
  late LatLng _selected;
  double _zoom = 16.0;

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

  void _nudge(double dLat, double dLng) {
    final next = LatLng(_selected.latitude + dLat, _selected.longitude + dLng);
    _selectPoint(next);
    _mapController.move(next, _zoom);
  }

  void _centerToArea() {
    const center = LatLng(
      SimulationAreaBounds.centerLat,
      SimulationAreaBounds.centerLng,
    );
    _selectPoint(center);
    _mapController.move(center, 16.0);
    setState(() => _zoom = 16.0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = WargaPalette.of(context);
    final insideArea = isInsideSimulationArea(
      _selected.latitude,
      _selected.longitude,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 240,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: insideArea ? p.glassBorder : scheme.error,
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
                  onTap: (_, point) => _selectPoint(point),
                  onPositionChanged: (camera, _) {
                    _zoom = camera.zoom;
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.aspira.app',
                    tileProvider: widget.tileProvider,
                    evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selected,
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: Semantics(
                          label: 'Pin lokasi laporan terpilih',
                          child: Icon(
                            Icons.location_on_rounded,
                            size: 44,
                            color: insideArea ? p.accent : scheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SimpleAttributionLayer.singleLink(
                    text: '© OpenStreetMap contributors',
                  ),
                ],
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceCard.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.glassBorder),
                  ),
                  child: Text(
                    'Ketuk peta untuk geser pin',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  children: [
                    _MiniMapControlButton(
                      icon: Icons.my_location_rounded,
                      tooltip: 'Pusatkan ke Desa Cantilan',
                      onPressed: _centerToArea,
                    ),
                    const SizedBox(height: 6),
                    _MiniMapControlButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Perbesar peta',
                      onPressed: () {
                        final nextZoom = (_zoom + 1).clamp(12.0, 19.0);
                        _mapController.move(_selected, nextZoom);
                        setState(() => _zoom = nextZoom);
                      },
                    ),
                    const SizedBox(height: 6),
                    _MiniMapControlButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'Perkecil peta',
                      onPressed: () {
                        final nextZoom = (_zoom - 1).clamp(12.0, 19.0);
                        _mapController.move(_selected, nextZoom);
                        setState(() => _zoom = nextZoom);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Koordinat: ${_selected.latitude.toStringAsFixed(5)}, '
                '${_selected.longitude.toStringAsFixed(5)}',
                style: TextStyle(
                  fontSize: 12,
                  color: p.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _nudge(0.0002, 0.0002),
              icon: const Icon(Icons.open_with_rounded, size: 16),
              label: const Text('Geser halus'),
            ),
          ],
        ),
        if (!insideArea)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: scheme.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Lokasi di luar area layanan Desa Cantilan.',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MiniMapControlButton extends StatelessWidget {
  const _MiniMapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Material(
      color: p.surfaceCard.withValues(alpha: 0.94),
      shape: CircleBorder(side: BorderSide(color: p.glassBorder)),
      elevation: 2,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 20, color: p.textPrimary),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      ),
    );
  }
}
