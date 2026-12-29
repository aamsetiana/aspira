// ============================================================================
// ASPIRA — Dasbor Ringkasan Grafik Admin (Pemilik: @lesmanafadel, Issue #11)
// ----------------------------------------------------------------------------
// Menampilkan KPI ringkasan, grafik batang per kategori (fl_chart), ringkasan
// per status (wajib berlabel teks StatusBadge), dan daftar laporan menunggu.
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
import '../../../shared/widgets/widgets.dart';
import '../../aspirations/data/aspiration_repository.dart';
import '../../reports/data/report_repository.dart';
import 'widgets/ubah_status_dialog.dart';

class DasborAdminPage extends ConsumerWidget {
  const DasborAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(reportsListProvider);
    final aspirationsAsync = ref.watch(
      aspirationsListProvider(AspirationSort.terbaru),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dasbor Admin'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang dasbor',
            onPressed: () {
              ref.invalidate(reportsListProvider);
              ref.invalidate(aspirationsListProvider(AspirationSort.terbaru));
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: reportsAsync.when(
        loading: () => const LoadingView(message: 'Memuat ringkasan dasbor...'),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat dasbor: $e',
          onRetry: () => ref.invalidate(reportsListProvider),
        ),
        data: (reports) {
          final aspirations = aspirationsAsync.value ?? const <Aspiration>[];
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
          final ditinjauAspirationCount = aspirations
              .where((a) => a.status == AspirationStatus.ditinjau)
              .length;

          return ResponsiveBuilder(
            builder: (context, size) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _KpiGrid(
                    size: size,
                    totalReports: reports.length,
                    menungguCount: menungguList.length,
                    diprosesCount: diprosesCount,
                    selesaiCount: selesaiCount,
                    totalAspirations: aspirations.length,
                    ditinjauAspirations: ditinjauAspirationCount,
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
    final scheme = Theme.of(context).colorScheme;
    final items = [
      _KpiItem(
        label: 'Total Laporan',
        value: '$totalReports',
        subtitle: 'Semua kategori',
        icon: Icons.assignment_outlined,
        color: scheme.primary,
      ),
      _KpiItem(
        label: 'Menunggu Verifikasi',
        value: '$menungguCount',
        subtitle: 'Perlu ditinjau',
        icon: Icons.hourglass_top_rounded,
        color: StatusColors.menunggu,
      ),
      _KpiItem(
        label: 'Sedang Diproses',
        value: '$diprosesCount',
        subtitle: 'Diverifikasi & ditangani',
        icon: Icons.engineering_outlined,
        color: StatusColors.diproses,
      ),
      _KpiItem(
        label: 'Laporan Selesai',
        value: '$selesaiCount',
        subtitle: '$totalAspirations aspirasi ($ditinjauAspirations ditinjau)',
        icon: Icons.check_circle_outline_rounded,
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
        mainAxisExtent: 126,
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
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.item});

  final _KpiItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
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
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Icon(item.icon, size: 20, color: item.color),
              ],
            ),
            Text(
              item.value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              item.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBarChartCard extends StatelessWidget {
  const _CategoryBarChartCard({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final counts = [
      reports.where((r) => r.kategori == ReportCategory.jalanRusak).length,
      reports.where((r) => r.kategori == ReportCategory.lampuMati).length,
      reports.where((r) => r.kategori == ReportCategory.sampah).length,
    ];
    final maxCount = counts.fold<int>(0, math.max);
    final maxY = math.max(4, maxCount + 1).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Laporan per Kategori',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Distribusi laporan warga berdasarkan jenis masalah.',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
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
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: 1,
                        getTitlesWidget: (val, _) {
                          if (val % 1 != 0) return const SizedBox.shrink();
                          return Text(
                            '${val.toInt()}',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= ReportCategory.values.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              ReportCategory.values[idx].shortLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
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
                            width: 28,
                            color: scheme.primary,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              toY: maxY,
                              color: scheme.surfaceContainerHighest.withValues(
                                alpha: 0.6,
                              ),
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
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  const _StatusBreakdownCard({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = math.max(1, reports.length);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Status',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Setiap status ditampilkan bersama label teks.',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            for (final status in ReportStatus.values) ...[
              Builder(
                builder: (context) {
                  final count =
                      reports.where((r) => r.status == status).length;
                  final ratio = count / total;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            StatusBadge(status: status),
                            Text(
                              '$count laporan',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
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
                            backgroundColor: scheme.surfaceContainerHighest,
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
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Laporan Menunggu Tindakan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Tidak ada laporan yang menunggu verifikasi saat ini.',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final r in pendingReports.take(5)) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${r.kode ?? r.id} · ${r.kategori.label}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${r.pelaporDisamarkan ?? 'Warga'} · ${r.alamat ?? r.deskripsi}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () => showUbahStatusDialog(context, report: r),
                    child: const Text('Tinjau'),
                  ),
                ),
                const Divider(height: 1),
              ],
          ],
        ),
      ),
    );
  }
}
