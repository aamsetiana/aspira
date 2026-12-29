// ============================================================================
// ASPIRA — Kelola Laporan Admin (Filter, Pencarian, & Modal Ubah Status)
// ----------------------------------------------------------------------------
// Seluruh data berasal langsung dari `reportsListProvider`.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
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
  final _searchController = TextEditingController();
  ReportStatus? _statusFilter;
  ReportCategory? _categoryFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Report> _applyFilters(List<Report> all) {
    final query = _searchController.text.trim().toLowerCase();
    return all.where((r) {
      if (_statusFilter != null && r.status != _statusFilter) return false;
      if (_categoryFilter != null && r.kategori != _categoryFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      final hay = [
        r.kode ?? '',
        r.id,
        r.kategori.label,
        r.deskripsi,
        r.alamat ?? '',
        r.pelaporDisamarkan ?? '',
      ].join(' ').toLowerCase();
      return hay.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final reportsAsync = ref.watch(reportsListProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Kelola Laporan')),
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          child: reportsAsync.when(
            loading: () => const LoadingView(message: 'Memuat daftar laporan...'),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat laporan: $e',
              onRetry: () => ref.invalidate(reportsListProvider),
            ),
            data: (allReports) {
              final filtered = _applyFilters(allReports);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText:
                                    'Cari kode, deskripsi, atau alamat laporan',
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: _searchController.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Hapus pencarian',
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                        },
                                        icon: const Icon(Icons.close_rounded),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _FilterPill(
                                    label: 'Semua',
                                    selected: _statusFilter == null,
                                    onTap: () =>
                                        setState(() => _statusFilter = null),
                                  ),
                                  for (final status in ReportStatus.values)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: _FilterPill(
                                        label: status.label,
                                        selected: _statusFilter == status,
                                        dotColor:
                                            tokens.statusForReport(status).fg,
                                        onTap: () => setState(
                                          () => _statusFilter = status,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _FilterPill(
                                    label: 'Semua Kategori',
                                    selected: _categoryFilter == null,
                                    onTap: () =>
                                        setState(() => _categoryFilter = null),
                                  ),
                                  for (final category in ReportCategory.values)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: _FilterPill(
                                        label: category.label,
                                        selected: _categoryFilter == category,
                                        onTap: () => setState(
                                          () => _categoryFilter = category,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? EmptyStateView(
                            icon: Icons.assignment_outlined,
                            title: allReports.isEmpty
                                ? 'Belum ada laporan masuk'
                                : 'Tidak ada laporan yang cocok dengan filter',
                            message: allReports.isEmpty
                                ? 'Laporan warga yang baru dikirim akan langsung tampil di halaman ini.'
                                : 'Coba ubah kata kunci pencarian atau pilih filter lain.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            itemCount: filtered.length,
                            itemBuilder: (context, i) {
                              final r = filtered[i];
                              return Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 1120),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _AdminReportCard(
                                      report: r,
                                      onChangeStatus: () => showUbahStatusDialog(
                                        context,
                                        report: r,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AdminReportCard extends StatelessWidget {
  const _AdminReportCard({
    required this.report,
    required this.onChangeStatus,
  });

  final Report report;
  final VoidCallback onChangeStatus;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final icon = switch (report.kategori) {
      ReportCategory.jalanRusak => Icons.route_rounded,
      ReportCategory.lampuMati => Icons.lightbulb_outline_rounded,
      ReportCategory.sampah => Icons.delete_outline_rounded,
    };

    return AspiraGlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.accentContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: tokens.onAccentContainer),
              ),
              const SizedBox(width: 12),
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
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${report.pelaporDisamarkan ?? 'Warga'} · ${report.alamat ?? 'Lokasi tersemat'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: tokens.textMuted),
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
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.thumb_up_alt_outlined,
                    size: 16,
                    color: tokens.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${report.jumlahDukungan} dukungan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: report.status.isFinal ? null : onChangeStatus,
                icon: Icon(
                  report.status.isFinal
                      ? Icons.check_circle_outline_rounded
                      : Icons.edit_outlined,
                  size: 18,
                ),
                label: Text(
                  report.status.isFinal ? 'Selesai (Final)' : 'Ubah Status',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Material(
      color: selected ? tokens.accent : tokens.glass,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? tokens.accent : tokens.glassBorder,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: selected ? tokens.onAccent : dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? tokens.onAccent : tokens.textPrimary,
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
