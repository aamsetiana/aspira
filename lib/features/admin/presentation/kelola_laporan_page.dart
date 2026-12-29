// ============================================================================
// ASPIRA — Kelola Laporan Admin (Pemilik: @lesmanafadel, Issue #10)
// ----------------------------------------------------------------------------
// Selaras dengan desain FigCraft `04 · Layar Admin — 2 · Kelola laporan` &
// RANCANGAN.md §7.2:
//   - Layar lebar (>= 840 px): tabel dengan kolom Pelapor (disamarkan),
//     Kategori, Lokasi, Status, Waktu, Aksi di dalam wadah kaca.
//   - Layar < 840 px: daftar kartu kaca dengan informasi & aksi lengkap.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../reports/data/report_repository.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';
import 'widgets/ubah_status_dialog.dart';

class KelolaLaporanPage extends ConsumerStatefulWidget {
  const KelolaLaporanPage({super.key});

  @override
  ConsumerState<KelolaLaporanPage> createState() => _KelolaLaporanPageState();
}

class _KelolaLaporanPageState extends ConsumerState<KelolaLaporanPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  ReportStatus? _selectedStatus;
  ReportCategory? _selectedCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Report> _applyFilters(List<Report> all) {
    final q = _query.trim().toLowerCase();
    return all.where((r) {
      if (_selectedStatus != null && r.status != _selectedStatus) return false;
      if (_selectedCategory != null && r.kategori != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      final kode = (r.kode ?? r.id).toLowerCase();
      final pelapor = (r.pelaporDisamarkan ?? 'warga').toLowerCase();
      final alamat = (r.alamat ?? '').toLowerCase();
      final deskripsi = r.deskripsi.toLowerCase();
      return kode.contains(q) ||
          pelapor.contains(q) ||
          alamat.contains(q) ||
          deskripsi.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsListProvider);
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: reportsAsync.when(
            loading: () =>
                const LoadingView(message: 'Memuat daftar laporan...'),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat laporan: $e',
              onRetry: () => ref.invalidate(reportsListProvider),
            ),
            data: (allReports) {
              final filtered = _applyFilters(allReports);
              final pendingCount = allReports
                  .where((r) => r.status == ReportStatus.menunggu)
                  .length;

              return ResponsiveBuilder(
                builder: (context, size) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kelola Laporan',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${allReports.length} laporan masuk · $pendingCount menunggu verifikasi',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            WargaGlassIconButton(
                              icon: p.isDark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              tooltip: 'Ganti mode tema',
                              onPressed: () => ref
                                  .read(themeModeProvider.notifier)
                                  .toggleLightDark(),
                            ),
                            const SizedBox(width: 8),
                            WargaGlassIconButton(
                              icon: Icons.refresh_rounded,
                              tooltip: 'Muat ulang laporan',
                              onPressed: () =>
                                  ref.invalidate(reportsListProvider),
                            ),
                          ],
                        ),
                      ),
                      _FilterHeader(
                        searchController: _searchController,
                        onQueryChanged: (val) => setState(() => _query = val),
                        selectedStatus: _selectedStatus,
                        onStatusChanged: (s) =>
                            setState(() => _selectedStatus = s),
                        selectedCategory: _selectedCategory,
                        onCategoryChanged: (c) =>
                            setState(() => _selectedCategory = c),
                        totalCount: allReports.length,
                        filteredCount: filtered.length,
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? EmptyStateView(
                                icon: Icons.assignment_outlined,
                                title: 'Tidak ada laporan cocok',
                                message:
                                    'Ubah kata kunci pencarian atau filter status/kategori.',
                                action: OutlinedButton.icon(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _query = '';
                                      _selectedStatus = null;
                                      _selectedCategory = null;
                                    });
                                  },
                                  icon:
                                      const Icon(Icons.filter_alt_off_rounded),
                                  label: const Text('Reset Filter'),
                                ),
                              )
                            : size.isExpanded
                            ? _DesktopReportTable(reports: filtered)
                            : _MobileReportList(reports: filtered),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FilterHeader extends StatelessWidget {
  const _FilterHeader({
    required this.searchController,
    required this.onQueryChanged,
    required this.selectedStatus,
    required this.onStatusChanged,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.totalCount,
    required this.filteredCount,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onQueryChanged;
  final ReportStatus? selectedStatus;
  final ValueChanged<ReportStatus?> onStatusChanged;
  final ReportCategory? selectedCategory;
  final ValueChanged<ReportCategory?> onCategoryChanged;
  final int totalCount;
  final int filteredCount;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: onQueryChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari kode, pelapor, atau lokasi...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: p.glass,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.glassBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.glassBorder),
                    ),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              searchController.clear();
                              onQueryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$filteredCount / $totalCount laporan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _GlassFilterPill(
                  label: 'Semua',
                  selected: selectedStatus == null,
                  onTap: () => onStatusChanged(null),
                ),
                const SizedBox(width: 8),
                for (final status in ReportStatus.values) ...[
                  _GlassFilterPill(
                    label: status.label,
                    selected: selectedStatus == status,
                    onTap: () => onStatusChanged(
                      selectedStatus == status ? null : status,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _GlassFilterPill(
                  label: 'Semua Kategori',
                  selected: selectedCategory == null,
                  onTap: () => onCategoryChanged(null),
                ),
                const SizedBox(width: 8),
                for (final cat in ReportCategory.values) ...[
                  _GlassFilterPill(
                    label: cat.label,
                    selected: selectedCategory == cat,
                    onTap: () => onCategoryChanged(
                      selectedCategory == cat ? null : cat,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassFilterPill extends StatelessWidget {
  const _GlassFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Material(
      color: selected ? p.accent : p.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: selected ? p.accent : p.glassBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? p.onAccent : p.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopReportTable extends StatelessWidget {
  const _DesktopReportTable({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WargaGlassCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.sizeOf(context).width - 320,
                ),
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(p.glassStrong),
                  dividerThickness: 0.7,
                  dataRowMinHeight: 60,
                  dataRowMaxHeight: 72,
                  columns: [
                    DataColumn(
                      label: Text(
                        'Pelapor',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Kategori',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Lokasi',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Status',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Waktu',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Aksi',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                  ],
                  rows: [
                    for (final r in reports)
                      DataRow(
                        cells: [
                          DataCell(
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.pelaporDisamarkan ?? 'Warga',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Text(
                                  r.kode ?? r.id,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              r.kategori.label,
                              style: TextStyle(color: p.textPrimary),
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: 220,
                              child: Text(
                                r.alamat ??
                                    '${r.latitude.toStringAsFixed(4)}, ${r.longitude.toStringAsFixed(4)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.textPrimary),
                              ),
                            ),
                          ),
                          DataCell(StatusBadge(status: r.status)),
                          DataCell(
                            Text(
                              _formatTanggal(r.dibuatPada),
                              style: TextStyle(color: p.textMuted),
                            ),
                          ),
                          DataCell(
                            OutlinedButton.icon(
                              onPressed: () =>
                                  showUbahStatusDialog(context, report: r),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: p.glassBorder),
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(Icons.edit_note_rounded,
                                  size: 18),
                              label: const Text('Ubah Status'),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: p.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pastikan foto hasil perbaikan diunggah sebelum mengubah status menjadi Selesai.',
                  style: TextStyle(fontSize: 12, color: p.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileReportList extends StatelessWidget {
  const _MobileReportList({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final r = reports[i];
        return WargaGlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${r.kode ?? r.id} · ${r.kategori.label}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: r.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Pelapor: ${r.pelaporDisamarkan ?? 'Warga'} · ${_formatTanggal(r.dibuatPada)}',
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
              const SizedBox(height: 4),
              Text(
                r.alamat ??
                    '${r.latitude.toStringAsFixed(5)}, ${r.longitude.toStringAsFixed(5)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: p.textPrimary),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => showUbahStatusDialog(context, report: r),
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accentContainer,
                    foregroundColor: p.onAccentContainer,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text('Ubah Status'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

const List<String> _bulanId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _formatTanggal(DateTime dt) {
  final local = dt.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${_bulanId[local.month - 1]} ${local.year}, $hh:$mm';
}
