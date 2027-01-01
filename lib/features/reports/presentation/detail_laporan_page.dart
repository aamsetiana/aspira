// ============================================================================
// ASPIRA — Detail Laporan & Garis Waktu (Pemilik: @BadotBae, Issue #7)
// ----------------------------------------------------------------------------
// Adaptif compact (< 600 px), medium (600–839 px) & expanded (>= 840 px),
// dilengkapi hero visual foto, foto hasil penanganan, garis waktu, dan CTA.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/report_repository.dart';
import 'widgets/report_owner_actions.dart';
import 'widgets/warga_glass_ui.dart';

class DetailLaporanPage extends ConsumerStatefulWidget {
  const DetailLaporanPage({required this.reportId, super.key});

  final String reportId;

  @override
  ConsumerState<DetailLaporanPage> createState() => _DetailLaporanPageState();
}

class _DetailLaporanPageState extends ConsumerState<DetailLaporanPage> {
  bool _toggling = false;

  Future<void> _onToggleSupport(Report report) async {
    if (_toggling) return;
    final profile = ref.read(currentProfileProvider);
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi masuk tidak ditemukan. Silakan masuk kembali.'),
        ),
      );
      return;
    }
    setState(() => _toggling = true);
    final result = await ref
        .read(reportRepositoryProvider)
        .toggleSupport(reportId: report.id, wargaId: profile.id);
    if (!mounted) return;
    setState(() => _toggling = false);

    result.when(
      success: (updated) {
        ref.invalidate(reportDetailProvider(widget.reportId));
        ref.invalidate(reportsListProvider);
        ref.invalidate(myReportsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.didukungOlehSaya
                  ? 'Laporan didukung (${updated.jumlahDukungan} dukungan).'
                  : 'Dukungan dibatalkan (${updated.jumlahDukungan} dukungan).',
            ),
          ),
        );
      },
      failure: (err) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err.message)));
      },
    );
  }

  Future<void> _onEditReport(Report report) async {
    final updated = await showEditReportDialog(context, ref, report: report);
    if (updated == null || !mounted) return;
    ref.invalidate(reportDetailProvider(widget.reportId));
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
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.laporanSaya);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(reportDetailProvider(widget.reportId));
    final currentUserId = ref.watch(currentProfileProvider)?.id;
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: detailAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat detail laporan: $e',
              onRetry: () =>
                  ref.invalidate(reportDetailProvider(widget.reportId)),
            ),
            data: (report) {
              final canEdit = canCitizenEditReport(report, currentUserId);
              final canDelete = canCitizenDeleteReport(report, currentUserId);
              return ResponsiveBuilder(
              builder: (context, size) {
                if (size.isExpanded) {
                  return _ExpandedDetail(
                    report: report,
                    toggling: _toggling,
                    canEdit: canEdit,
                    canDelete: canDelete,
                    onEdit: () => _onEditReport(report),
                    onDelete: () => _onDeleteReport(report),
                    onToggleSupport: () => _onToggleSupport(report),
                  );
                }

                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, 20),
                        children: [
                          _HeroReportHeader(
                            report: report,
                            toggling: _toggling,
                            onToggleSupport: () => _onToggleSupport(report),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  report.kategori.label,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  report.deskripsi,
                                  style: TextStyle(
                                    color: p.textMuted,
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _ReporterMetaRow(report: report),
                                const SizedBox(height: 12),
                                _LocationPillCard(report: report),
                                if (canEdit || canDelete) ...[
                                  const SizedBox(height: 12),
                                  ReportOwnerActionRow(
                                    canEdit: canEdit,
                                    canDelete: canDelete,
                                    onEdit: () => _onEditReport(report),
                                    onDelete: () => _onDeleteReport(report),
                                  ),
                                ],
                                _PhotoGallerySection(report: report),
                                const SizedBox(height: 20),
                                _TimelineSection(entries: report.riwayatStatus),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                        child: _SupportPillCard(
                          report: report,
                          toggling: _toggling,
                          onPressed: () => _onToggleSupport(report),
                        ),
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

class _ExpandedDetail extends StatelessWidget {
  const _ExpandedDetail({
    required this.report,
    required this.toggling,
    required this.canEdit,
    required this.canDelete,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleSupport,
  });

  final Report report;
  final bool toggling;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleSupport;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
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
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Detail laporan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: report.status),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: _HeroReportHeader(
                  report: report,
                  toggling: toggling,
                  onToggleSupport: onToggleSupport,
                  height: 310,
                  showBackButton: false,
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    report.kategori.label,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    report.deskripsi,
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ReporterMetaRow(report: report),
                  const SizedBox(height: 12),
                  _LocationPillCard(report: report),
                  if (canEdit || canDelete) ...[
                    const SizedBox(height: 12),
                    ReportOwnerActionRow(
                      canEdit: canEdit,
                      canDelete: canDelete,
                      onEdit: onEdit,
                      onDelete: onDelete,
                    ),
                  ],
                  _PhotoGallerySection(report: report),
                  const SizedBox(height: 18),
                  _TimelineSection(entries: report.riwayatStatus),
                  const SizedBox(height: 18),
                  _SupportPillCard(
                    report: report,
                    toggling: toggling,
                    onPressed: onToggleSupport,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroReportHeader extends StatelessWidget {
  const _HeroReportHeader({
    required this.report,
    required this.toggling,
    required this.onToggleSupport,
    this.height = 256,
    this.showBackButton = true,
  });

  final Report report;
  final bool toggling;
  final VoidCallback onToggleSupport;
  final double height;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ReportPhotoImage(report: report, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x440C0B10),
                    Color(0x220C0B10),
                    Color(0xAA0C0B10),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (showBackButton)
                        Material(
                          color: Colors.black.withValues(alpha: 0.42),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(Routes.beranda);
                              }
                            },
                            child: const SizedBox(
                              width: 48,
                              height: 48,
                              child: Icon(
                                Icons.arrow_back_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Material(
                        color: report.didukungOlehSaya
                            ? p.accent
                            : Colors.black.withValues(alpha: 0.42),
                        shape: CircleBorder(
                          side: report.didukungOlehSaya
                              ? BorderSide.none
                              : BorderSide(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: toggling ? null : onToggleSupport,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              report.didukungOlehSaya
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: report.didukungOlehSaya
                                  ? p.onAccent
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.48),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Row(
                      children: [
                        Flexible(child: StatusBadge(status: report.status)),
                        const SizedBox(width: 8),
                        Text(
                          '${report.kode ?? report.id}'
                          '${report.fotos.isNotEmpty ? ' · ${report.fotos.length} foto' : ''}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
}

class _ReporterMetaRow extends StatelessWidget {
  const _ReporterMetaRow({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final reporter = report.pelaporDisamarkan ?? 'Warga';
    return Row(
      children: [
        WargaInitialsAvatar(name: reporter, size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pelapor',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
              Text(
                reporter,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Text(
          '${report.jumlahDukungan}',
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.star_outline_rounded, color: p.gold, size: 20),
      ],
    );
  }
}

class _LocationPillCard extends StatelessWidget {
  const _LocationPillCard({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 18,
      onTap: () => context.go(Routes.peta),
      child: Row(
        children: [
          Icon(Icons.location_on_outlined, color: p.textMuted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              report.alamat ??
                  '${report.latitude.toStringAsFixed(4)}, '
                      '${report.longitude.toStringAsFixed(4)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textMuted),
        ],
      ),
    );
  }
}

class _PhotoGallerySection extends StatelessWidget {
  const _PhotoGallerySection({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final hasilFotos =
        report.fotos.where((f) => f.jenis == PhotoKind.hasil).toList();
    final buktiFotos =
        report.fotos.where((f) => f.jenis == PhotoKind.bukti).toList();
    final showBukti = buktiFotos.length > 1;

    if (hasilFotos.isEmpty && !showBukti) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasilFotos.isNotEmpty) ...[
            Text(
              'Foto hasil penanganan',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final photo in hasilFotos)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ReportPhotoImage(
                      report: report,
                      photo: photo,
                      width: 148,
                      height: 108,
                    ),
                  ),
              ],
            ),
          ],
          if (showBukti) ...[
            if (hasilFotos.isNotEmpty) const SizedBox(height: 16),
            Text(
              'Foto bukti (${buktiFotos.length})',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final photo in buktiFotos)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ReportPhotoImage(
                      report: report,
                      photo: photo,
                      width: 112,
                      height: 84,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineSection extends StatelessWidget {
  const _TimelineSection({required this.entries});

  final List<StatusHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Progres penanganan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${entries.length} tahap',
              style: TextStyle(color: p.textMuted, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          Text(
            'Belum ada riwayat perubahan status.',
            style: TextStyle(color: p.textMuted),
          )
        else
          for (var i = 0; i < entries.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TimelineCard(
                entry: entries[i],
                isLatest: i == entries.length - 1,
              ),
            ),
      ],
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.entry, required this.isLatest});

  final StatusHistoryEntry entry;
  final bool isLatest;

  String _stepTitle(ReportStatus status) => switch (status) {
    ReportStatus.menunggu => 'Laporan diterima',
    ReportStatus.diverifikasi => 'Diverifikasi petugas',
    ReportStatus.diproses => 'Sedang diperbaiki',
    ReportStatus.selesai => 'Selesai ditangani',
    ReportStatus.ditolak => 'Laporan ditolak',
  };

  IconData _stepIcon(ReportStatus status) => switch (status) {
    ReportStatus.menunggu => Icons.check_rounded,
    ReportStatus.diverifikasi => Icons.verified_user_outlined,
    ReportStatus.diproses => Icons.lightbulb_outline_rounded,
    ReportStatus.selesai => Icons.task_alt_rounded,
    ReportStatus.ditolak => Icons.close_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final statusColor = StatusColors.forStatus(entry.status);
    final displayStatusColor = p.isDark
        ? Color.lerp(statusColor, Colors.white, 0.35)!
        : statusColor;

    return WargaGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderRadius: 22,
      roseTint: isLatest,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isLatest
                  ? p.glassStrong
                  : Colors.white.withValues(alpha: p.isDark ? 0.92 : 0.96),
              shape: BoxShape.circle,
              border: isLatest ? Border.all(color: p.glassBorder) : null,
            ),
            child: Icon(
              _stepIcon(entry.status),
              size: 22,
              color: isLatest ? p.textPrimary : const Color(0xFF1A1420),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _stepTitle(entry.status),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatShortDateTimeId(entry.dibuatPada),
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            entry.status.label,
            style: TextStyle(
              color: displayStatusColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 2),
          Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 18),
        ],
      ),
    );
  }
}

class _SupportPillCard extends StatelessWidget {
  const _SupportPillCard({
    required this.report,
    required this.toggling,
    required this.onPressed,
  });

  final Report report;
  final bool toggling;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final supported = report.didukungOlehSaya;

    if (!supported) {
      return Material(
        color: p.accent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: toggling ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.onAccent.withValues(alpha: 0.78),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite_border_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dukung laporan ini',
                        style: TextStyle(
                          color: p.onAccent,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${report.jumlahDukungan} warga mendukung',
                        style: TextStyle(
                          color: p.onAccent.withValues(alpha: 0.75),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.onAccent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return WargaGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 999,
      roseTint: true,
      onTap: toggling ? null : onPressed,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.glassStrong,
              shape: BoxShape.circle,
              border: Border.all(color: p.glassBorder),
            ),
            child: Icon(Icons.check_rounded, color: p.textPrimary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Laporan didukung',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${report.jumlahDukungan} warga mendukung',
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, color: p.onAccent, size: 22),
          ),
        ],
      ),
    );
  }
}
