// ============================================================================
// ASPIRA — Layar Peta Laporan (Pemilik: @lesmanafadel, Issue #9)
// ----------------------------------------------------------------------------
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

class PetaPage extends ConsumerStatefulWidget {
  const PetaPage({super.key});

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Laporan'),
        actions: [
          IconButton(
            tooltip: 'Pusatkan peta ke Desa Cantilan',
            onPressed: _centerMap,
            icon: const Icon(Icons.my_location_rounded),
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
                return Column(
                  children: [
                    filterBar,
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(flex: 3, child: mapWidget),
                          const VerticalDivider(width: 1),
                          SizedBox(
                            width: 360,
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
                );
              }

              return Column(
                children: [
                  filterBar,
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(child: mapWidget),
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
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  'Tidak ada laporan pada kategori ini.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          FilterChip(
            label: Text('Semua (${allReports.length})'),
            selected: selectedCategory == null,
            onSelected: (_) => onChanged(null),
          ),
          const SizedBox(width: 8),
          for (final cat in ReportCategory.values) ...[
            FilterChip(
              avatar: Icon(_iconForCategory(cat), size: 18),
              label: Text(
                '${cat.label} (${allReports.where((r) => r.kategori == cat).length})',
              ),
              selected: selectedCategory == cat,
              onSelected: (_) =>
                  onChanged(selectedCategory == cat ? null : cat),
            ),
            const SizedBox(width: 8),
          ],
        ],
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
  });

  final MapController mapController;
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
    final scheme = Theme.of(context).colorScheme;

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
              evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
            ),
            MarkerLayer(
              markers: [
                for (final report in reports)
                  Marker(
                    point: LatLng(report.latitude, report.longitude),
                    width: 52,
                    height: 52,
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
          top: 12,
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
          top: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Text(
              '${reports.length} titik laporan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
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
    final scheme = Theme.of(context).colorScheme;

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
              width: isSelected ? 44 : 36,
              height: isSelected ? 44 : 36,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? scheme.onPrimary : Colors.white,
                  width: isSelected ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: isSelected ? 10 : 5,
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
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      elevation: 3,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: scheme.onSurface),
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
            padding: const EdgeInsets.all(12),
            child: _ReportSummaryCard(report: selected!),
          ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: reports.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final r = reports[index];
              final isSelected = selected?.id == r.id;
              return Card(
                elevation: isSelected ? 2 : 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: ListTile(
                  minVerticalPadding: 10,
                  leading: Icon(
                    _iconForCategory(r.kategori),
                    color: StatusColors.forStatus(r.status),
                  ),
                  title: Text(
                    '${r.kode ?? r.id} · ${r.kategori.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    r.alamat ?? r.deskripsi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: StatusBadge(status: r.status),
                  onTap: () => onSelectReport(r),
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
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _iconForCategory(report.kategori),
                  size: 20,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${report.kode ?? report.id} · ${report.kategori.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: report.status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              report.alamat ??
                  '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              report.deskripsi,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.thumb_up_outlined,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  '${report.jumlahDukungan} dukungan',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      context.push(Routes.detailLaporan(report.id)),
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
