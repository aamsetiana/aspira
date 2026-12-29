// ============================================================================
// ASPIRA — Layar Peta Laporan (Pemilik: @lesmanafadel, Issue #9)
// ----------------------------------------------------------------------------
// Selaras dengan desain FigCraft `03 · Layar Warga — Peta` (Obsidian Plum /
// Pearl Mauve Glass).
// Catatan UX: saat pin lokasi A/B diketuk, kamera peta TIDAK melompat otomatis;
// cukup perbarui kartu ringkas laporan di bawah/samping.
// Wajib tampilkan atribusi peta & area sentuh minimal 48x48 dp.
// ============================================================================

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/area_bounds.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/report_repository.dart';
import 'widgets/warga_glass_ui.dart';

class PetaPage extends ConsumerStatefulWidget {
  const PetaPage({this.tileProvider, super.key});

  final TileProvider? tileProvider;

  @override
  ConsumerState<PetaPage> createState() => _PetaPageState();
}

class _PetaPageState extends ConsumerState<PetaPage> {
  late final MapController _mapController;
  ReportCategory? _selectedCategory;
  String? _selectedReportId;
  double _zoom = 15.0;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  List<Report> _filterReports(List<Report> all) {
    if (_selectedCategory == null) return all;
    return all.where((r) => r.kategori == _selectedCategory).toList();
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
    // Catatan UX: JANGAN memindahkan kamera peta saat pin diketuk.
    setState(() => _selectedReportId = report.id);
  }

  void _centerMap() {
    _mapController.move(
      const LatLng(
        SimulationAreaBounds.centerLat,
        SimulationAreaBounds.centerLng,
      ),
      15.0,
    );
    setState(() => _zoom = 15.0);
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsListProvider);
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        title: const Text('Peta Laporan'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: WargaGlassIconButton(
              icon: Icons.my_location_rounded,
              tooltip: 'Pusatkan peta ke Desa Cantilan',
              onPressed: _centerMap,
            ),
          ),
        ],
      ),
      body: reportsAsync.when(
        loading: () => const LoadingView(message: 'Memuat peta laporan...'),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat laporan peta: $e',
          onRetry: () => ref.invalidate(reportsListProvider),
        ),
        data: (allReports) {
          final filtered = _filterReports(allReports);
          final selected = _resolveSelected(filtered);

          return ResponsiveBuilder(
            builder: (context, size) {
              final filterBar = _CategoryFilterBar(
                allReports: allReports,
                selectedCategory: _selectedCategory,
                onChanged: (cat) => setState(() => _selectedCategory = cat),
              );

              final mapWidget = _InteractiveReportMap(
                mapController: _mapController,
                tileProvider: widget.tileProvider,
                reports: filtered,
                selectedReport: selected,
                zoom: _zoom,
                onZoomChanged: (z) => _zoom = z,
                onZoomIn: () {
                  final next = (_zoom + 1).clamp(12.0, 19.0);
                  _mapController.move(_mapController.camera.center, next);
                  setState(() => _zoom = next);
                },
                onZoomOut: () {
                  final next = (_zoom - 1).clamp(12.0, 19.0);
                  _mapController.move(_mapController.camera.center, next);
                  setState(() => _zoom = next);
                },
                onCenter: _centerMap,
                onPinTap: _selectReport,
              );

              if (size.isExpanded) {
                return WargaAmbientBackdrop(
                  child: Column(
                    children: [
                      filterBar,
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 8, 16),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: mapWidget,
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
                );
              }

              return Stack(
                children: [
                  Positioned.fill(child: mapWidget),
                  Positioned(
                    top: 8,
                    left: 0,
                    right: 0,
                    child: filterBar,
                  ),
                  if (selected != null)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: _ReportSummaryCard(report: selected),
                    )
                  else
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: WargaGlassCard(
                        strong: true,
                        borderRadius: 20,
                        child: Text(
                          'Tidak ada laporan pada kategori ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: p.textMuted,
                          ),
                        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          _MapFilterPill(
            label: 'Semua (${allReports.length})',
            selected: selectedCategory == null,
            onTap: () => onChanged(null),
          ),
          const SizedBox(width: 8),
          for (final cat in ReportCategory.values) ...[
            _MapFilterPill(
              icon: _iconForCategory(cat),
              label:
                  '${cat.label} (${allReports.where((r) => r.kategori == cat).length})',
              selected: selectedCategory == cat,
              onTap: () => onChanged(selectedCategory == cat ? null : cat),
            ),
            const SizedBox(width: 8),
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
    final p = WargaPalette.of(context);
    return Material(
      color: selected ? p.accent : p.surfaceCard.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? p.accent : p.glassBorder,
        ),
      ),
      elevation: selected ? 2 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? p.onAccent : p.textPrimary,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? p.onAccent : p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveReportMap extends StatelessWidget {
  const _InteractiveReportMap({
    required this.mapController,
    required this.reports,
    required this.selectedReport,
    required this.zoom,
    required this.onZoomChanged,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onCenter,
    required this.onPinTap,
    this.tileProvider,
  });

  final MapController mapController;
  final TileProvider? tileProvider;
  final List<Report> reports;
  final Report? selectedReport;
  final double zoom;
  final ValueChanged<double> onZoomChanged;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onCenter;
  final ValueChanged<Report> onPinTap;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);

    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: const LatLng(
              SimulationAreaBounds.centerLat,
              SimulationAreaBounds.centerLng,
            ),
            initialZoom: zoom,
            minZoom: 12,
            maxZoom: 19,
            onPositionChanged: (camera, _) => onZoomChanged(camera.zoom),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.aspira.app',
              tileProvider: tileProvider,
              evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
            ),
            MarkerLayer(
              markers: [
                for (final report in reports)
                  Marker(
                    point: LatLng(report.latitude, report.longitude),
                    width: 54,
                    height: 54,
                    alignment: Alignment.topCenter,
                    child: _ReportMarkerPin(
                      report: report,
                      isSelected: selectedReport?.id == report.id,
                      onTap: () => onPinTap(report),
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
          top: 64,
          right: 12,
          child: Column(
            children: [
              _MapOverlayButton(
                icon: Icons.add_rounded,
                tooltip: 'Perbesar peta',
                onPressed: onZoomIn,
              ),
              const SizedBox(height: 8),
              _MapOverlayButton(
                icon: Icons.remove_rounded,
                tooltip: 'Perkecil peta',
                onPressed: onZoomOut,
              ),
              const SizedBox(height: 8),
              _MapOverlayButton(
                icon: Icons.my_location_rounded,
                tooltip: 'Pusatkan ke Desa Cantilan',
                onPressed: onCenter,
              ),
            ],
          ),
        ),
        Positioned(
          top: 64,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: p.surfaceCard.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.glassBorder),
            ),
            child: Text(
              '${reports.length} titik laporan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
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
    final statusColor = StatusColors.forStatus(report.status);
    final p = WargaPalette.of(context);

    return Semantics(
      button: true,
      label:
          'Pin laporan ${report.kode ?? report.id}, ${report.kategori.label}, status ${report.status.label}',
      child: Tooltip(
        message: '${report.kode ?? report.id} · ${report.kategori.label}',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: isSelected ? 46 : 38,
              height: isSelected ? 46 : 38,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? p.gold : Colors.white,
                  width: isSelected ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.32),
                    blurRadius: isSelected ? 12 : 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                _iconForCategory(report.kategori),
                color: Colors.white,
                size: isSelected ? 22 : 18,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapOverlayButton extends StatelessWidget {
  const _MapOverlayButton({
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
      elevation: 3,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: p.textPrimary),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      ),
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
    if (reports.isEmpty) {
      return const EmptyStateView(
        icon: Icons.location_off_outlined,
        title: 'Belum ada laporan',
        message: 'Tidak ada laporan untuk kategori yang dipilih.',
      );
    }

    return Column(
      children: [
        if (selected != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 12),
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
              return WargaGlassCard(
                roseTint: isSelected,
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                onTap: () => onSelectReport(r),
                child: Row(
                  children: [
                    Icon(
                      _iconForCategory(r.kategori),
                      color: StatusColors.forStatus(r.status),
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
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r.alamat ?? r.deskripsi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: WargaPalette.of(context).textMuted,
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

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Material(
      color: p.surfaceCard.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: p.glassBorder),
      ),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.accentContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _iconForCategory(report.kategori),
                    size: 20,
                    color: p.onAccentContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${report.kode ?? report.id} · ${report.kategori.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      Text(
                        report.alamat ??
                            '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: report.status),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              report.deskripsi,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: p.textPrimary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.thumb_up_outlined,
                  size: 16,
                  color: p.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${report.jumlahDukungan} dukungan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () =>
                      context.push(Routes.detailLaporan(report.id)),
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Lihat Detail'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

IconData _iconForCategory(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => Icons.edit_road_rounded,
  ReportCategory.lampuMati => Icons.lightbulb_outline_rounded,
  ReportCategory.sampah => Icons.delete_outline_rounded,
};
