// ============================================================================
// ASPIRA — Kelola Laporan Admin (selaras FigCraft 04 · Layar Admin)
// ----------------------------------------------------------------------------
// Seluruh data berasal langsung dari `reportsListProvider`.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../reports/data/report_repository.dart';
import 'widgets/admin_ui.dart';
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
    final compactWindow = MediaQuery.sizeOf(context).width < kBreakpointMedium;
    final bottomPad = adminBottomPadding(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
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
              final waitingCount = allReports
                  .where((r) => r.status == ReportStatus.menunggu)
                  .length;
              Report? firstEditable;
              for (final r in filtered) {
                if (!r.status.isFinal) {
                  firstEditable = r;
                  break;
                }
              }
              final firstReviewable =
                  firstEditable ?? (filtered.isNotEmpty ? filtered.first : null);

              return LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 760;
                  final hPad = compactWindow ? 16.0 : 24.0;

                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(hPad, 16, hPad, bottomPad),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AdminPageHeader(
                              title: 'Kelola laporan',
                              subtitle:
                                  '${allReports.length} laporan masuk · $waitingCount menunggu verifikasi',
                              compact: compactWindow,
                            ),
                            if (compactWindow) ...[
                              const SizedBox(height: 16),
                              const AdminCompactTabBar(
                                active: AdminCompactTab.laporan,
                              ),
                            ],
                            const SizedBox(height: 18),
                            TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText:
                                    'Cari kode, deskripsi, atau alamat laporan',
                                prefixIcon: const Icon(Icons.search_rounded),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: BorderSide(
                                    color: tokens.glassBorder,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: BorderSide(
                                    color: tokens.glassBorder,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: BorderSide(
                                    color: tokens.accent,
                                    width: 1.5,
                                  ),
                                ),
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
                            const SizedBox(height: 14),
                            if (wide)
                              Row(
                                children: [
                                  Expanded(
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: _StatusFilterRow(
                                        selected: _statusFilter,
                                        onSelect: (s) =>
                                            setState(() => _statusFilter = s),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      shape: const StadiumBorder(),
                                      minimumSize: const Size(0, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                    ),
                                    onPressed: firstReviewable == null
                                        ? null
                                        : () => showUbahStatusDialog(
                                            context,
                                            report: firstReviewable,
                                          ),
                                    icon: const Icon(
                                      Icons.rate_review_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Tinjau aduan'),
                                  ),
                                ],
                              )
                            else
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: _StatusFilterRow(
                                  selected: _statusFilter,
                                  onSelect: (s) =>
                                      setState(() => _statusFilter = s),
                                ),
                              ),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  AdminFilterPill(
                                    label: 'Semua kategori',
                                    selected: _categoryFilter == null,
                                    onTap: () =>
                                        setState(() => _categoryFilter = null),
                                  ),
                                  for (final category in ReportCategory.values)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: AdminFilterPill(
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
                            const SizedBox(height: 18),
                            if (filtered.isEmpty)
                              AspiraGlassCard(
                                borderRadius: 28,
                                child: EmptyStateView(
                                  icon: Icons.assignment_outlined,
                                  title: allReports.isEmpty
                                      ? 'Belum ada laporan masuk'
                                      : 'Tidak ada laporan yang cocok dengan filter',
                                  message: allReports.isEmpty
                                      ? 'Laporan warga yang baru dikirim akan langsung tampil di halaman ini.'
                                      : 'Coba ubah kata kunci pencarian atau pilih filter lain.',
                                ),
                              )
                            else if (wide)
                              AdminReportTable(
                                reports: filtered,
                                onAction: (report) => showUbahStatusDialog(
                                  context,
                                  report: report,
                                ),
                              )
                            else
                              Column(
                                children: [
                                  for (var i = 0; i < filtered.length; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: AdminCompactReportCard(
                                        report: filtered[i],
                                        highlight: i == 0,
                                        onAction: () => showUbahStatusDialog(
                                          context,
                                          report: filtered[i],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            const SizedBox(height: 16),
                            AspiraGlassCard(
                              borderRadius: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: tokens.textMuted,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Pastikan foto hasil perbaikan diunggah sebelum mengubah status menjadi Selesai.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textMuted,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                  if (wide && firstReviewable != null) ...[
                                    const SizedBox(width: 12),
                                    TextButton.icon(
                                      onPressed: () => showUbahStatusDialog(
                                        context,
                                        report: firstReviewable,
                                      ),
                                      icon: const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 16,
                                      ),
                                      iconAlignment: IconAlignment.end,
                                      label: const Text('Tinjau aduan'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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

class _StatusFilterRow extends StatelessWidget {
  const _StatusFilterRow({
    required this.selected,
    required this.onSelect,
  });

  final ReportStatus? selected;
  final ValueChanged<ReportStatus?> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Row(
      children: [
        AdminFilterPill(
          label: 'Semua',
          selected: selected == null,
          onTap: () => onSelect(null),
        ),
        for (final status in ReportStatus.values)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: AdminFilterPill(
              label: status.label,
              selected: selected == status,
              dotColor: tokens.statusForReport(status).fg,
              onTap: () => onSelect(status),
            ),
          ),
      ],
    );
  }
}
