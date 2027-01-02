// ============================================================================
// ASPIRA — Layar Peta Laporan (selaras FigCraft 03 · Google Maps Satelit)
// ----------------------------------------------------------------------------
// Catatan UX wajib:
// - Saat pin laporan A/B diketuk, kamera peta TIDAK bergeser otomatis; hanya
//   penanda aktif, label tempat, dan kartu ringkas yang berubah.
// - Identitas pelapor tidak pernah ditampilkan atau dicari di peta publik.
// - Selalu menampilkan pil atribusi peta yang jelas & area sentuh >= 48×48 dp.
// ============================================================================

import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/area_bounds.dart';
import '../../../core/supabase.dart';
import '../../../services/location_service.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/report_repository.dart';
import 'widgets/map_style.dart';
import 'widgets/warga_glass_ui.dart';

class PetaPage extends ConsumerStatefulWidget {
  const PetaPage({this.tileProvider, super.key});

  final TileProvider? tileProvider;

  @override
  ConsumerState<PetaPage> createState() => _PetaPageState();
}

class _PetaPageState extends ConsumerState<PetaPage> {
  late final MapController _mapController;
  final _searchController = TextEditingController();
  StreamSubscription<LocationPoint>? _locationSub;

  AspiraMapLayer _layer = AspiraMapLayer.satellite;
  ReportCategory? _selectedCategory;
  String? _selectedReportId;
  LatLng? _userLocation;
  double _zoom = 15.0;
  bool _mapReady = false;
  bool _hasCenteredOnUser = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _startLiveLocation();
  }

  @override
  void dispose() {
    _locationSub?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _startLiveLocation() {
    _locationSub = ref.read(locationServiceProvider).watchPosition().listen(
      (point) {
        if (!mounted) return;
        final current = LatLng(point.latitude, point.longitude);
        setState(() => _userLocation = current);
        if (!_hasCenteredOnUser && _mapReady) {
          _hasCenteredOnUser = true;
          _moveCamera(current, 16.0);
        }
      },
      onError: (_) {},
    );
  }

  List<Report> _filterReports(List<Report> all) {
    final query = _searchController.text.trim().toLowerCase();
    return all.where((r) {
      if (_selectedCategory != null && r.kategori != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      // Hanya mencari field publik; identitas pelapor tidak pernah dipakai di peta.
      final hay = [
        r.kode ?? '',
        r.id,
        r.kategori.label,
        r.alamat ?? '',
        r.deskripsi,
      ].join(' ').toLowerCase();
      return hay.contains(query);
    }).toList();
  }

  Report? _resolveSelected(List<Report> filtered) {
    if (filtered.isEmpty) return null;
    if (_selectedReportId != null) {
      for (final r in filtered) {
        if (r.id == _selectedReportId) return r;
      }
    }
    return filtered.first;
  }

  void _selectReport(Report report) {
    // Aturan UX: JANGAN memindahkan kamera peta saat pin/item dipilih.
    setState(() => _selectedReportId = report.id);
  }

  void _toggleLayer() {
    setState(() => _layer = _layer.toggled);
  }

  void _moveCamera(LatLng center, double zoom) {
    if (!_mapReady) return;
    _mapController.move(center, zoom);
    if (mounted) {
      setState(() => _zoom = zoom);
    }
  }

  Future<void> _centerOrLocate() async {
    if (_locating) return;
    setState(() => _locating = true);

    final locService = ref.read(locationServiceProvider);
    final result = await locService.getCurrentLocation();
    if (!mounted) return;
    setState(() => _locating = false);

    result.when(
      success: (point) {
        final current = LatLng(point.latitude, point.longitude);
        setState(() => _userLocation = current);
        _hasCenteredOnUser = true;
        _moveCamera(current, 16.0);
      },
      failure: (error) {
        final lastUser = _userLocation;
        if (lastUser != null) {
          _moveCamera(lastUser, 16.0);
          return;
        }
        final isServiceOff = error.code == 'location_service_disabled';
        final isPermDenied =
            error.code?.startsWith('location_permission_') ?? false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            action: (isServiceOff || isPermDenied)
                ? SnackBarAction(
                    label: 'Pengaturan',
                    onPressed: () {
                      if (isServiceOff) {
                        locService.openLocationSettings();
                      } else {
                        locService.openAppPermissionSettings();
                      }
                    },
                  )
                : null,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsListProvider);
    final tokens = AspiraThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.background,
      body: reportsAsync.when(
        loading: () => const AspiraAmbientBackdrop(
          child: LoadingView(message: 'Memuat peta laporan...'),
        ),
        error: (e, _) => AspiraAmbientBackdrop(
          child: ErrorRetryView(
            message: 'Gagal memuat laporan peta: $e',
            onRetry: () => ref.invalidate(reportsListProvider),
          ),
        ),
        data: (allReports) {
          final filtered = _filterReports(allReports);
          final selected = _resolveSelected(filtered);

          return ResponsiveBuilder(
            builder: (context, size) {
              final searchBar = _MapSearchBar(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                onClear: () {
                  _searchController.clear();
                  setState(() {});
                },
              );

              final filterBar = _CategoryFilterBar(
                allReports: allReports,
                selectedCategory: _selectedCategory,
                onChanged: (cat) => setState(() => _selectedCategory = cat),
              );

              final mapControls = _MapControlColumn(
                layer: _layer,
                locating: _locating,
                onToggleLayer: _toggleLayer,
                onZoomIn: () {
                  if (!_mapReady) return;
                  final next = (_zoom + 1).clamp(12.0, 19.0);
                  _moveCamera(_mapController.camera.center, next);
                },
                onZoomOut: () {
                  if (!_mapReady) return;
                  final next = (_zoom - 1).clamp(12.0, 19.0);
                  _moveCamera(_mapController.camera.center, next);
                },
                onLocate: _centerOrLocate,
              );

              final mapCore = _InteractiveReportMap(
                mapController: _mapController,
                tileProvider: widget.tileProvider,
                layer: _layer,
                reports: filtered,
                selectedReport: selected,
                userLocation: _userLocation,
                initialZoom: _zoom,
                onMapReady: () {
                  _mapReady = true;
                  final user = _userLocation;
                  if (user != null && !_hasCenteredOnUser) {
                    _hasCenteredOnUser = true;
                    _moveCamera(user, 16.0);
                  }
                },
                onZoomChanged: (z) => _zoom = z,
                onPinTap: _selectReport,
              );

              if (size.isExpanded) {
                return AspiraAmbientBackdrop(
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Row(
                            children: [
                              Expanded(flex: 5, child: searchBar),
                              const SizedBox(width: 12),
                              Expanded(flex: 6, child: filterBar),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    8,
                                    16,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: Stack(
                                      children: [
                                        Positioned.fill(child: mapCore),
                                        Positioned(
                                          top: 12,
                                          left: 12,
                                          child: _ReportCountPill(
                                            count: filtered.length,
                                          ),
                                        ),
                                        Positioned(
                                          top: 12,
                                          right: 12,
                                          child: mapControls,
                                        ),
                                        Positioned(
                                          left: 12,
                                          bottom: 12,
                                          child: MapAttributionPill(
                                            layer: _layer,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 380,
                                child: _SideReportPanel(
                                  reports: filtered,
                                  selected: selected,
                                  onSelectReport: _selectReport,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final mediaPaddingBottom = MediaQuery.paddingOf(context).bottom;
              final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
              final hasShellDockInset =
                  (mediaPaddingBottom - viewPaddingBottom) >= 48.0;
              final bottomClearance = size.isCompact
                  ? (hasShellDockInset
                        ? mediaPaddingBottom + 10.0
                        : viewPaddingBottom + 14.0)
                  : 16.0;

              return Stack(
                children: [
                  Positioned.fill(child: mapCore),
                  // Scrim gradasi bawah lembut agar atribusi & kartu ringkas terbaca
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 200,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x000C0B10),
                              Color(0x380C0B10),
                              Color(0x8F0C0B10),
                            ],
                            stops: [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                            child: searchBar,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: filterBar,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: MediaQuery.paddingOf(context).top + 120,
                    child: mapControls,
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: bottomClearance,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            MapAttributionPill(layer: _layer),
                            _ReportCountPill(count: filtered.length),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (selected != null)
                          _ReportSummaryCard(report: selected)
                        else
                          AspiraGlassCard(
                            strong: true,
                            borderRadius: 22,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Text(
                              'Tidak ada laporan yang cocok dengan filter atau pencarian ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: tokens.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _MapSearchBar extends ConsumerWidget {
  const _MapSearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: tokens.surfaceCard.withValues(alpha: 0.96),
              shape: StadiumBorder(
                side: BorderSide(color: tokens.glassBorder),
              ),
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: TextStyle(fontSize: 14, color: tokens.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Cari jalan, alamat, atau jenis laporan',
                  hintStyle: TextStyle(fontSize: 13, color: tokens.textMuted),
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: tokens.textMuted,
                  ),
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: onClear,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        MapFloatingControlButton(
          icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          tooltip: 'Ganti mode tampilan',
          onPressed: () =>
              ref.read(themeModeProvider.notifier).toggleLightDark(brightness),
        ),
      ],
    );
  }
}

class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({
    required this.allReports,
    required this.selectedCategory,
    required this.onChanged,
  });

  final List<Report> allReports;
  final ReportCategory? selectedCategory;
  final ValueChanged<ReportCategory?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _MapFilterPill(
            label: 'Semua (${allReports.length})',
            selected: selectedCategory == null,
            onTap: () => onChanged(null),
          ),
          for (final cat in ReportCategory.values) ...[
            const SizedBox(width: 8),
            _MapFilterPill(
              icon: _iconForCategory(cat),
              label:
                  '${cat.shortLabel} (${allReports.where((r) => r.kategori == cat).length})',
              selected: selectedCategory == cat,
              onTap: () => onChanged(selectedCategory == cat ? null : cat),
            ),
          ],
        ],
      ),
    );
  }
}

class _MapFilterPill extends StatelessWidget {
  const _MapFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              widthFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Material(
                  color: selected
                      ? tokens.accent
                      : tokens.surfaceCard.withValues(alpha: 0.94),
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: selected ? tokens.accent : tokens.glassBorder,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(
                            icon,
                            size: 16,
                            color: selected
                                ? tokens.onAccent
                                : tokens.textPrimary,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: selected
                                ? tokens.onAccent
                                : tokens.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapControlColumn extends StatelessWidget {
  const _MapControlColumn({
    required this.layer,
    required this.locating,
    required this.onToggleLayer,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onLocate,
  });

  final AspiraMapLayer layer;
  final bool locating;
  final VoidCallback onToggleLayer;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MapFloatingControlButton(
          icon: Icons.layers_rounded,
          tooltip: 'Ganti lapisan peta (${layer.label})',
          active: layer == AspiraMapLayer.standard,
          onPressed: onToggleLayer,
        ),
        const SizedBox(height: 8),
        MapFloatingControlButton(
          icon: Icons.add_rounded,
          tooltip: 'Perbesar peta',
          onPressed: onZoomIn,
        ),
        const SizedBox(height: 8),
        MapFloatingControlButton(
          icon: Icons.remove_rounded,
          tooltip: 'Perkecil peta',
          onPressed: onZoomOut,
        ),
        const SizedBox(height: 8),
        MapFloatingControlButton(
          icon: locating ? Icons.gps_fixed_rounded : Icons.my_location_rounded,
          tooltip: 'Pusatkan ke lokasi saya',
          onPressed: onLocate,
        ),
      ],
    );
  }
}

class _ReportCountPill extends StatelessWidget {
  const _ReportCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: tokens.surfaceCard.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tokens.glassBorder),
        ),
        child: Text(
          '$count titik',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _InteractiveReportMap extends StatelessWidget {
  const _InteractiveReportMap({
    required this.mapController,
    required this.layer,
    required this.reports,
    required this.selectedReport,
    required this.userLocation,
    required this.initialZoom,
    required this.onMapReady,
    required this.onZoomChanged,
    required this.onPinTap,
    this.tileProvider,
  });

  final MapController mapController;
  final TileProvider? tileProvider;
  final AspiraMapLayer layer;
  final List<Report> reports;
  final Report? selectedReport;
  final LatLng? userLocation;
  final double initialZoom;
  final VoidCallback onMapReady;
  final ValueChanged<double> onZoomChanged;
  final ValueChanged<Report> onPinTap;

  @override
  Widget build(BuildContext context) {
    final ordered = [
      for (final r in reports)
        if (r.id != selectedReport?.id) r,
      for (final r in reports)
        if (r.id == selectedReport?.id) r,
    ];

    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: const LatLng(
          SimulationAreaBounds.centerLat,
          SimulationAreaBounds.centerLng,
        ),
        initialZoom: initialZoom,
        minZoom: 12,
        maxZoom: 19,
        onMapReady: onMapReady,
        onPositionChanged: (camera, _) => onZoomChanged(camera.zoom),
      ),
      children: [
        ...buildAspiraMapTileLayers(layer: layer, tileProvider: tileProvider),
        MarkerLayer(
          markers: [
            if (userLocation != null)
              Marker(
                point: userLocation!,
                width: 56,
                height: 56,
                alignment: Alignment.center,
                child: const MapUserLocationDot(),
              ),
            for (final report in ordered)
              Marker(
                point: LatLng(report.latitude, report.longitude),
                width: report.id == selectedReport?.id ? 196 : 48,
                height: report.id == selectedReport?.id ? 86 : 52,
                alignment: Alignment.topCenter,
                child: _ReportMarkerPin(
                  report: report,
                  isSelected: report.id == selectedReport?.id,
                  onTap: () => onPinTap(report),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReportMarkerPin extends StatelessWidget {
  const _ReportMarkerPin({
    required this.report,
    required this.isSelected,
    required this.onTap,
  });

  final Report report;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final statusColor = StatusColors.forStatus(report.status);
    final placeLabel = report.alamat?.trim().isNotEmpty == true
        ? report.alamat!.trim()
        : report.kategori.label;

    final pin = Semantics(
      button: true,
      selected: isSelected,
      label:
          'Laporan ${report.kode ?? report.id}, ${report.kategori.label}, status ${report.status.label}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: GoogleMapsTeardropPin(
          color: statusColor,
          icon: _iconForCategory(report.kategori),
          selected: isSelected,
          highlightBorder: tokens.gold,
        ),
      ),
    );

    if (!isSelected) return pin;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IgnorePointer(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 192),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: tokens.surfaceCard.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.glassBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    placeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        pin,
      ],
    );
  }
}

class _SideReportPanel extends StatelessWidget {
  const _SideReportPanel({
    required this.reports,
    required this.selected,
    required this.onSelectReport,
  });

  final List<Report> reports;
  final Report? selected;
  final ValueChanged<Report> onSelectReport;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    if (reports.isEmpty) {
      return const EmptyStateView(
        icon: Icons.location_off_outlined,
        title: 'Belum ada laporan',
        message: 'Tidak ada laporan yang cocok dengan filter atau pencarian.',
      );
    }

    return Column(
      children: [
        if (selected != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
            child: _ReportSummaryCard(report: selected!),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 16),
            itemCount: reports.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final r = reports[index];
              final isSelected = selected?.id == r.id;
              return AspiraGlassCard(
                roseTint: isSelected,
                borderRadius: 18,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                onTap: () => onSelectReport(r),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: tokens.statusForReport(r.status).bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _iconForCategory(r.kategori),
                        size: 20,
                        color: tokens.statusForReport(r.status).fg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.kode ?? r.id} · ${r.kategori.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r.alamat ?? r.deskripsi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: r.status),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ReportSummaryCard extends StatelessWidget {
  const _ReportSummaryCard({required this.report});

  final Report report;

  bool _hasNetworkPhoto() {
    for (final item in report.fotos) {
      final url = item.publicUrl?.trim();
      if (url != null &&
          (url.startsWith('http://') || url.startsWith('https://'))) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final showPhotoWidget =
        !isSupabaseConfigured || kDemoMode || _hasNetworkPhoto();

    return DecoratedBox(
      key: const ValueKey('peta-summary-card'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: tokens.cardShadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: tokens.surfaceCard.withValues(alpha: 0.96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: tokens.glassBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: reduceMotion ? 100 : 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: Column(
              key: ValueKey(report.id),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: showPhotoWidget
                            ? ReportPhotoImage(
                                report: report,
                                width: 60,
                                height: 60,
                              )
                            : DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: categoryGradient(report.kategori),
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    _iconForCategory(report.kategori),
                                    size: 26,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: StatusBadge(status: report.status),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                report.kode ?? report.id,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textMuted,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report.kategori.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            report.alamat ??
                                '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      size: 15,
                      color: tokens.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${report.jumlahDukungan} dukungan · ${formatRelativeId(report.diperbaruiPada)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => GoRouter.maybeOf(
                        context,
                      )?.push(Routes.detailLaporan(report.id)),
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.accent,
                        foregroundColor: tokens.onAccent,
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      iconAlignment: IconAlignment.end,
                      label: const Text('Lihat Detail'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData _iconForCategory(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => Icons.route_rounded,
  ReportCategory.lampuMati => Icons.lightbulb_outline_rounded,
  ReportCategory.sampah => Icons.delete_outline_rounded,
  ReportCategory.drainase => Icons.water_drop_outlined,
  ReportCategory.fasilitasUmum => Icons.domain_rounded,
  ReportCategory.lainnya => Icons.category_outlined,
};
