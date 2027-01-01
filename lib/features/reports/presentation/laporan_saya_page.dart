// ============================================================================
// ASPIRA — Laporan Saya / Riwayat (Pemilik: @BadotBae, Issue #7)
// ----------------------------------------------------------------------------
// Adaptif compact (< 600 px) & expanded (>= 600 px) dengan cincin filter
// status melingkar sesuai desain FigCraft `03 · Layar Warga`.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/report_repository.dart';
import 'widgets/report_owner_actions.dart';
import 'widgets/warga_glass_ui.dart';

class LaporanSayaPage extends ConsumerStatefulWidget {
  const LaporanSayaPage({super.key});

  @override
  ConsumerState<LaporanSayaPage> createState() => _LaporanSayaPageState();
}

class _LaporanSayaPageState extends ConsumerState<LaporanSayaPage> {
  ReportStatus? _filter;

  Future<void> _onEditReport(Report report) async {
    final updated = await showEditReportDialog(context, ref, report: report);
    if (updated == null || !mounted) return;
    ref.invalidate(reportDetailProvider(report.id));
    ref.invalidate(reportsListProvider);
    ref.invalidate(myReportsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Laporan berhasil diperbarui.')),
    );
  }

  Future<void> _onDeleteReport(Report report) async {
    final deleted = await showDeleteReportDialog(context, ref, report: report);
    if (!deleted || !mounted) return;
    ref.invalidate(reportsListProvider);
    ref.invalidate(myReportsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Laporan berhasil dihapus.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mineAsync = ref.watch(myReportsProvider);
    final currentUserId = ref.watch(currentProfileProvider)?.id;
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: mineAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat riwayat: $e',
              onRetry: () => ref.invalidate(myReportsProvider),
            ),
            data: (items) {
              final filtered = _filter == null
                  ? items
                  : items.where((r) => r.status == _filter).toList();

              return ResponsiveBuilder(
                builder: (context, size) {
                  final wide = size.useWideLayout;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      wide ? 24 : 16,
                      wide ? 18 : 12,
                      wide ? 24 : 16,
                      wide ? 32 : 108,
                    ),
                    children: [
                      Row(
                        children: [
                          WargaGlassIconButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Kembali',
                            onPressed: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(Routes.beranda);
                              }
                            },
                          ),
                          const Spacer(),
                          Material(
                            color: p.glass,
                            shape: StadiumBorder(
                              side: BorderSide(color: p.glassBorder),
                            ),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => context.go(Routes.lapor),
                              child: Container(
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Lapor',
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.add_rounded,
                                      size: 20,
                                      color: p.textPrimary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Laporan saya',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${items.length} laporan tercatat',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _StatusRingFilterRow(
                        items: items,
                        selected: _filter,
                        onSelect: (s) => setState(() {
                          _filter = _filter == s ? null : s;
                        }),
                      ),
                      const SizedBox(height: 20),
                      if (items.isEmpty)
                        EmptyStateView(
                          title: 'Belum ada laporan',
                          message:
                              'Laporan yang Anda kirim akan muncul di sini.',
                          action: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor: p.onAccent,
                            ),
                            onPressed: () => context.go(Routes.lapor),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Buat laporan pertama'),
                          ),
                        )
                      else if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Tidak ada laporan ${_filter?.label ?? ''}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ketuk status aktif lagi untuk menampilkan semua.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: p.textMuted,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Material(
                                color: p.glass,
                                shape: StadiumBorder(
                                  side: BorderSide(color: p.glassBorder),
                                ),
                                child: InkWell(
                                  customBorder: const StadiumBorder(),
                                  onTap: () => setState(() => _filter = null),
                                  child: Container(
                                    height: 48,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Tampilkan semua',
                                          style: TextStyle(
                                            color: p.textPrimary,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (wide)
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final r in filtered)
                              SizedBox(
                                width: 380,
                                child: _MyReportCard(
                                  report: r,
                                  currentUserId: currentUserId,
                                  onEdit: () => _onEditReport(r),
                                  onDelete: () => _onDeleteReport(r),
                                ),
                              ),
                          ],
                        )
                      else
                        for (final r in filtered)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _MyReportCard(
                              report: r,
                              currentUserId: currentUserId,
                              onEdit: () => _onEditReport(r),
                              onDelete: () => _onDeleteReport(r),
                            ),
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

class _StatusRingFilterRow extends StatelessWidget {
  const _StatusRingFilterRow({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<Report> items;
  final ReportStatus? selected;
  final ValueChanged<ReportStatus> onSelect;

  int _count(ReportStatus status) =>
      items.where((r) => r.status == status).length;

  String _shortLabel(ReportStatus status) => switch (status) {
    ReportStatus.menunggu => 'Tunggu',
    ReportStatus.diverifikasi => 'Verif',
    ReportStatus.diproses => 'Proses',
    ReportStatus.selesai => 'Selesai',
    ReportStatus.ditolak => 'Ditolak',
  };

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    const statuses = [
      ReportStatus.menunggu,
      ReportStatus.diverifikasi,
      ReportStatus.diproses,
      ReportStatus.selesai,
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final st in statuses) ...[
          Expanded(
            child: Builder(
              builder: (context) {
                final count = _count(st);
                final isSelected = selected == st;
                return Semantics(
                  button: true,
                  label: 'Saring status ${st.label}, $count laporan',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => onSelect(st),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          Text(
                            _shortLabel(st),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected ? p.textPrimary : p.textMuted,
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected ? p.glassRose : p.glass,
                              border: Border.all(
                                width: isSelected ? 2.5 : 1,
                                color: isSelected ? p.gold : p.glassBorder,
                              ),
                            ),
                            child: Text(
                              isSelected ? '$count/${items.length}' : '$count',
                              style: TextStyle(
                                color: isSelected ? p.textPrimary : p.textMuted,
                                fontSize: isSelected ? 14 : 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _MyReportCard extends StatelessWidget {
  const _MyReportCard({
    required this.report,
    required this.currentUserId,
    required this.onEdit,
    required this.onDelete,
  });

  final Report report;
  final String? currentUserId;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final canEdit = canCitizenEditReport(report, currentUserId);
    final canDelete = canCitizenDeleteReport(report, currentUserId);

    return WargaGlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 24,
      roseTint: report.status == ReportStatus.diproses,
      onTap: () => context.go(Routes.detailLaporan(report.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ReportPhotoImage(
                  report: report,
                  width: 76,
                  height: 76,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: StatusBadge(status: report.status)),
                        const SizedBox(width: 8),
                        if (report.kode != null)
                          Text(
                            report.kode!,
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.kategori.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${report.alamat ?? report.deskripsi} · '
                      '${formatRelativeId(report.diperbaruiPada)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (canEdit || canDelete) ...[
            const SizedBox(height: 12),
            ReportOwnerActionRow(
              canEdit: canEdit,
              canDelete: canDelete,
              compact: true,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
          ],
        ],
      ),
    );
  }
}
