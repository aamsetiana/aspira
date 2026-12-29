// ============================================================================
// ASPIRA — Dasbor Ringkasan Grafik Admin (Pemilik: @lesmanafadel, Issue #11)
// ----------------------------------------------------------------------------
// Selaras dengan desain FigCraft `04 · Layar Admin — 1 · Dasbor`:
// Obsidian Plum / Pearl Mauve Glass, kartu KPI sorotan kaca mawar, grafik
// batang ber-track kaca, distribusi status berlabel teks, & pratinjau tabel.
// ============================================================================

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../aspirations/data/aspiration_repository.dart';
import '../../reports/data/report_repository.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';
import 'widgets/ubah_status_dialog.dart';

class DasborAdminPage extends ConsumerWidget {
  const DasborAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(reportsListProvider);
    final aspirationsAsync = ref.watch(
      aspirationsListProvider(AspirationSort.terbaru),
    );
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: reportsAsync.when(
            loading: () =>
                const LoadingView(message: 'Memuat ringkasan dasbor...'),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat dasbor: $e',
              onRetry: () => ref.invalidate(reportsListProvider),
            ),
            data: (reports) {
              final aspirations =
                  aspirationsAsync.value ?? const <Aspiration>[];
              final menungguList = reports
                  .where((r) => r.status == ReportStatus.menunggu)
                  .toList();
              final diprosesCount = reports
                  .where(
                    (r) =>
                        r.status == ReportStatus.diverifikasi ||
                        r.status == ReportStatus.diproses,
                  )
                  .length;
              final selesaiCount =
                  reports.where((r) => r.status == ReportStatus.selesai).length;
              final ditinjauAspirations = aspirations
                  .where((a) => a.status == AspirationStatus.ditinjau)
                  .length;

              return ResponsiveBuilder(
                builder: (context, size) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      _AdminHeader(
                        title: 'Dasbor Admin',
                        subtitle:
                            'Ringkasan laporan warga · ${reports.length} laporan masuk',
                        onRefresh: () {
                          ref.invalidate(reportsListProvider);
                          ref.invalidate(
                            aspirationsListProvider(AspirationSort.terbaru),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      _KpiGrid(
                        size: size,
                        totalReports: reports.length,
                        menungguCount: menungguList.length,
                        diprosesCount: diprosesCount,
                        selesaiCount: selesaiCount,
                        totalAspirations: aspirations.length,
                        ditinjauAspirations: ditinjauAspirations,
                      ),
                      const SizedBox(height: 16),
                      if (size.useWideLayout)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: _CategoryBarChartCard(reports: reports),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: _StatusBreakdownCard(reports: reports),
                            ),
                          ],
                        )
                      else ...[
                        _CategoryBarChartCard(reports: reports),
                        const SizedBox(height: 16),
                        _StatusBreakdownCard(reports: reports),
                      ],
                      const SizedBox(height: 16),
                      _PendingReportsCard(
                        pendingReports: menungguList,
                        onViewAll: () => context.go(Routes.adminLaporan),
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

class _AdminHeader extends ConsumerWidget {
  const _AdminHeader({
    required this.title,
    required this.subtitle,
    required this.onRefresh,
  });

  final String title;
  final String subtitle;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WargaPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
            ],
          ),
        ),
        WargaGlassIconButton(
          icon: p.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          tooltip: 'Ganti mode tema',
          onPressed: () =>
              ref.read(themeModeProvider.notifier).toggleLightDark(),
        ),
        const SizedBox(width: 8),
        WargaGlassIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Muat ulang dasbor',
          onPressed: onRefresh,
        ),
      ],
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.size,
    required this.totalReports,
    required this.menungguCount,
    required this.diprosesCount,
    required this.selesaiCount,
    required this.totalAspirations,
    required this.ditinjauAspirations,
  });

  final WindowSize size;
  final int totalReports;
  final int menungguCount;
  final int diprosesCount;
  final int selesaiCount;
  final int totalAspirations;
  final int ditinjauAspirations;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final items = [
      _KpiItem(
        label: 'Laporan masuk',
        value: '$totalReports',
        subtitle: 'Semua kategori',
        icon: Icons.trending_up_rounded,
        color: p.accent,
        roseHighlight: true,
      ),
      _KpiItem(
        label: 'Menunggu',
        value: '$menungguCount',
        subtitle: 'perlu verifikasi',
        icon: Icons.hourglass_top_rounded,
        color: StatusColors.menunggu,
      ),
      _KpiItem(
        label: 'Diproses',
        value: '$diprosesCount',
        subtitle: 'sedang dikerjakan',
        icon: Icons.engineering_outlined,
        color: StatusColors.diproses,
      ),
      _KpiItem(
        label: 'Selesai',
        value: '$selesaiCount',
        subtitle: '$totalAspirations aspirasi ($ditinjauAspirations ditinjau)',
        icon: Icons.check_circle_rounded,
        color: StatusColors.selesai,
      ),
    ];

    final crossAxisCount = switch (size) {
      WindowSize.compact => 2,
      WindowSize.medium => 2,
      WindowSize.expanded => 4,
    };

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 146,
      ),
      itemBuilder: (context, i) => _KpiCard(item: items[i]),
    );
  }
}

class _KpiItem {
  const _KpiItem({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.roseHighlight = false,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool roseHighlight;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.item});

  final _KpiItem item;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      roseTint: item.roseHighlight,
      borderRadius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
              ),
              Icon(item.icon, size: 20, color: item.color),
            ],
          ),
          Text(
            item.value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          Text(
            item.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: p.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBarChartCard extends StatelessWidget {
  const _CategoryBarChartCard({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final counts = [
      reports.where((r) => r.kategori == ReportCategory.jalanRusak).length,
      reports.where((r) => r.kategori == ReportCategory.lampuMati).length,
      reports.where((r) => r.kategori == ReportCategory.sampah).length,
    ];
    final maxCount = counts.fold<int>(0, math.max);
    final maxY = math.max(4, maxCount + 1).toDouble();

    return WargaGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Laporan per Kategori',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Text(
                'Total ${reports.length} laporan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: p.glassBorder,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= counts.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '${counts[idx]}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: 1,
                      getTitlesWidget: (val, meta) {
                        if (val % 1 != 0) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            '${val.toInt()}',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= ReportCategory.values.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            ReportCategory.values[idx].shortLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < counts.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: counts[i].toDouble(),
                          width: 26,
                          color: p.accent,
                          borderRadius: BorderRadius.circular(999),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxY,
                            color: p.glassStrong,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  const _StatusBreakdownCard({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final total = math.max(1, reports.length);

    return WargaGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Setiap status selalu berlabel teks.',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          const SizedBox(height: 16),
          for (final status in ReportStatus.values) ...[
            Builder(
              builder: (context) {
                final count = reports.where((r) => r.status == status).length;
                final ratio = count / total;
                final pct = (ratio * 100).round();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(child: StatusBadge(status: status)),
                          const SizedBox(width: 8),
                          Text(
                            '$pct% · $count',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          color: StatusColors.forStatus(status),
                          backgroundColor: p.glassStrong,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingReportsCard extends StatelessWidget {
  const _PendingReportsCard({
    required this.pendingReports,
    required this.onViewAll,
  });

  final List<Report> pendingReports;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Laporan Menunggu Tindakan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (pendingReports.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Tidak ada laporan yang menunggu verifikasi saat ini.',
                style: TextStyle(fontSize: 14, color: p.textMuted),
              ),
            )
          else
            for (final r in pendingReports.take(5)) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.kode ?? r.id} · ${r.kategori.label}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${r.pelaporDisamarkan ?? 'Warga'} · ${r.alamat ?? r.deskripsi}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () =>
                          showUbahStatusDialog(context, report: r),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.glassBorder),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Tinjau'),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.glassBorder),
            ],
        ],
      ),
    );
  }
}
