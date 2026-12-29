// ============================================================================
// ASPIRA — Kelola Laporan Admin (Pemilik: @lesmanafadel, Issue #10)
// ----------------------------------------------------------------------------
// Adaptif sesuai RANCANGAN.md §7.2:
//   - Layar lebar (>= 840 px): tabel dengan kolom Pelapor (disamarkan),
//     Kategori, Lokasi, Status, Waktu, Aksi.
//   - Layar < 840 px: daftar kartu dengan informasi & aksi lengkap.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../reports/data/report_repository.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Laporan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang laporan',
            onPressed: () => ref.invalidate(reportsListProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: reportsAsync.when(
        loading: () => const LoadingView(message: 'Memuat daftar laporan...'),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat laporan: $e',
          onRetry: () => ref.invalidate(reportsListProvider),
        ),
        data: (allReports) {
          final filtered = _applyFilters(allReports);

          return ResponsiveBuilder(
            builder: (context, size) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  const Divider(height: 1),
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
                              icon: const Icon(Icons.filter_alt_off_rounded),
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
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua Status'),
                  selected: selectedStatus == null,
                  onSelected: (_) => onStatusChanged(null),
                ),
                const SizedBox(width: 8),
                for (final status in ReportStatus.values) ...[
                  FilterChip(
                    label: Text(status.label),
                    selected: selectedStatus == status,
                    onSelected: (_) => onStatusChanged(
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
                ChoiceChip(
                  label: const Text('Semua Kategori'),
                  selected: selectedCategory == null,
                  onSelected: (_) => onCategoryChanged(null),
                ),
                const SizedBox(width: 8),
                for (final cat in ReportCategory.values) ...[
                  ChoiceChip(
                    label: Text(cat.label),
                    selected: selectedCategory == cat,
                    onSelected: (_) => onCategoryChanged(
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

class _DesktopReportTable extends StatelessWidget {
  const _DesktopReportTable({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: MediaQuery.sizeOf(context).width - 300,
            ),
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(
                scheme.surfaceContainerHighest.withValues(alpha: 0.6),
              ),
              dataRowMinHeight: 60,
              dataRowMaxHeight: 72,
              columns: const [
                DataColumn(label: Text('Pelapor')),
                DataColumn(label: Text('Kategori')),
                DataColumn(label: Text('Lokasi')),
                DataColumn(label: Text('Status')),
                DataColumn(label: Text('Waktu')),
                DataColumn(label: Text('Aksi')),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              r.kode ?? r.id,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(Text(r.kategori.label)),
                      DataCell(
                        SizedBox(
                          width: 220,
                          child: Text(
                            r.alamat ??
                                '${r.latitude.toStringAsFixed(4)}, ${r.longitude.toStringAsFixed(4)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(StatusBadge(status: r.status)),
                      DataCell(Text(_formatTanggal(r.dibuatPada))),
                      DataCell(
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              showUbahStatusDialog(context, report: r),
                          icon: const Icon(Icons.edit_note_rounded, size: 18),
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
    );
  }
}

class _MobileReportList extends StatelessWidget {
  const _MobileReportList({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final r = reports[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${r.kode ?? r.id} · ${r.kategori.label}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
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
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  r.alamat ??
                      '${r.latitude.toStringAsFixed(5)}, ${r.longitude.toStringAsFixed(5)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    onPressed: () => showUbahStatusDialog(context, report: r),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Ubah Status'),
                  ),
                ),
              ],
            ),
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
