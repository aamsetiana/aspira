// ============================================================================
// ASPIRA — Dasbor Admin (selaras FigCraft 04 · Layar Admin)
// ----------------------------------------------------------------------------
// Seluruh metrik, grafik kategori, distribusi status, dan tabel/kartu laporan
// berasal langsung dari `reportsListProvider` & `aspirationsListProvider`.
// ============================================================================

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
import 'widgets/admin_ui.dart';
import 'widgets/ubah_status_dialog.dart';

class DasborAdminPage extends ConsumerWidget {
  const DasborAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final reportsAsync = ref.watch(reportsListProvider);
    final aspirationsAsync = ref.watch(
      aspirationsListProvider(AspirationSort.terbaru),
    );
    final compactWindow = MediaQuery.sizeOf(context).width < kBreakpointMedium;
    final bottomPad = adminBottomPadding(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: reportsAsync.when(
            loading: () => const LoadingView(message: 'Memuat data dasbor...'),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat dasbor: $e',
              onRetry: () => ref.invalidate(reportsListProvider),
            ),
            data: (reports) {
              final aspirations =
                  aspirationsAsync.value ?? const <Aspiration>[];
              final waiting = reports
                  .where((r) => r.status == ReportStatus.menunggu)
                  .length;
              final active = reports
                  .where(
                    (r) =>
                        r.status == ReportStatus.diverifikasi ||
                        r.status == ReportStatus.diproses,
                  )
                  .length;
              final done = reports
                  .where((r) => r.status == ReportStatus.selesai)
                  .length;
              final donePercent = reports.isEmpty
                  ? 0
                  : ((done / reports.length) * 100).round();
              final recent = reports.take(5).toList();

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
                              title: 'Dasbor Admin',
                              subtitle:
                                  'Ringkasan laporan warga · ${reports.length} total laporan',
                              compact: compactWindow,
                            ),
                            const SizedBox(height: 20),
                            _KpiGrid(
                              wide: wide,
                              total: reports.length,
                              waiting: waiting,
                              active: active,
                              done: done,
                              donePercent: donePercent,
                              onOpenReports: () =>
                                  GoRouter.maybeOf(
                                    context,
                                  )?.go(Routes.adminLaporan),
                            ),
                            const SizedBox(height: 20),
                            if (wide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: _CategoryBarChartCard(
                                      reports: reports,
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  Expanded(
                                    flex: 5,
                                    child: _StatusDistributionCard(
                                      reports: reports,
                                      aspirationCount: aspirations.length,
                                      onManageAspirations: () =>
                                          GoRouter.maybeOf(
                                            context,
                                          )?.go(Routes.adminAspirasi),
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              _CategoryBarChartCard(reports: reports),
                              const SizedBox(height: 16),
                              _StatusDistributionCard(
                                reports: reports,
                                aspirationCount: aspirations.length,
                                onManageAspirations: () =>
                                    GoRouter.maybeOf(
                                      context,
                                    )?.go(Routes.adminAspirasi),
                              ),
                            ],
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Laporan terbaru',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () => GoRouter.maybeOf(
                                    context,
                                  )?.go(Routes.adminLaporan),
                                  icon: const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                  ),
                                  iconAlignment: IconAlignment.end,
                                  label: const Text('Kelola semua'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (recent.isEmpty)
                              const AspiraGlassCard(
                                borderRadius: 28,
                                child: EmptyStateView(
                                  icon: Icons.inbox_outlined,
                                  title: 'Belum ada laporan masuk',
                                  message:
                                      'Laporan warga yang baru dikirim akan langsung tampil di sini.',
                                ),
                              )
                            else if (wide)
                              AdminReportTable(
                                reports: recent,
                                onAction: (report) => showUbahStatusDialog(
                                  context,
                                  report: report,
                                ),
                              )
                            else
                              Column(
                                children: [
                                  for (var i = 0; i < recent.length; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: AdminCompactReportCard(
                                        report: recent[i],
                                        highlight: i == 0,
                                        onAction: () => showUbahStatusDialog(
                                          context,
                                          report: recent[i],
                                        ),
                                      ),
                                    ),
                                ],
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

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.wide,
    required this.total,
    required this.waiting,
    required this.active,
    required this.done,
    required this.donePercent,
    required this.onOpenReports,
  });

  final bool wide;
  final int total;
  final int waiting;
  final int active;
  final int done;
  final int donePercent;
  final VoidCallback onOpenReports;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final cards = [
      _KpiCard(
        label: 'Total Laporan',
        value: '$total',
        sub: 'Semua status',
        icon: Icons.layers_rounded,
        iconColor: tokens.accent,
        iconBg: tokens.accentContainer,
        hero: true,
        onTap: onOpenReports,
      ),
      _KpiCard(
        label: 'Menunggu',
        value: '$waiting',
        sub: 'Perlu verifikasi',
        icon: Icons.schedule_rounded,
        iconColor: tokens.statusMenunggu.fg,
        iconBg: tokens.statusMenunggu.bg,
      ),
      _KpiCard(
        label: 'Diproses',
        value: '$active',
        sub: 'Sedang dikerjakan',
        icon: Icons.sync_rounded,
        iconColor: tokens.statusDiproses.fg,
        iconBg: tokens.statusDiproses.bg,
      ),
      _KpiCard(
        label: 'Selesai',
        value: '$done',
        sub: '$donePercent% tuntas',
        icon: Icons.check_rounded,
        iconColor: tokens.statusSelesai.fg,
        iconBg: tokens.statusSelesai.bg,
      ),
    ];

    if (wide) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 14),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 12),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.hero = false,
    this.onTap,
  });

  final String label;
  final String value;
  final String sub;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final bool hero;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return AspiraGlassCard(
      roseTint: hero,
      borderRadius: 24,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: iconBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 14, color: iconColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (hero)
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: tokens.onAccent,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: tokens.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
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
    final tokens = AspiraThemeTokens.of(context);
    final counts = {
      for (final cat in ReportCategory.values)
        cat: reports.where((r) => r.kategori == cat).length,
    };
    final maxCount = counts.values.fold<int>(
      1,
      (prev, curr) => curr > prev ? curr : prev,
    );

    return AspiraGlassCard(
      borderRadius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Laporan per kategori',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Total ${reports.length} laporan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              for (final cat in ReportCategory.values)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: cat == ReportCategory.values.last ? 0 : 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            adminCategoryIcon(cat),
                            size: 16,
                            color: tokens.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cat.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${counts[cat]}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: tokens.surfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.centerLeft,
                        child: AnimatedFractionallySizedBox(
                          duration: const Duration(milliseconds: 360),
                          curve: Curves.easeOutCubic,
                          widthFactor: reports.isEmpty || counts[cat] == 0
                              ? 0.0
                              : (counts[cat]! / maxCount).clamp(0.08, 1.0),
                          heightFactor: 1.0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tokens.accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusDistributionCard extends StatelessWidget {
  const _StatusDistributionCard({
    required this.reports,
    required this.aspirationCount,
    required this.onManageAspirations,
  });

  final List<Report> reports;
  final int aspirationCount;
  final VoidCallback onManageAspirations;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final total = reports.isEmpty ? 1 : reports.length;
    final rejectedCount = reports
        .where((r) => r.status == ReportStatus.ditolak)
        .length;
    final statuses = [
      ReportStatus.menunggu,
      ReportStatus.diverifikasi,
      ReportStatus.diproses,
      ReportStatus.selesai,
      if (rejectedCount > 0) ReportStatus.ditolak,
    ];

    return AspiraGlassCard(
      borderRadius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Distribusi status',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: onManageAspirations,
                child: Text('Aspirasi ($aspirationCount)'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final status in statuses) ...[
            Builder(
              builder: (context) {
                final count = reports.where((r) => r.status == status).length;
                final ratio = reports.isEmpty ? 0.0 : count / total;
                final pct = reports.isEmpty ? 0 : (ratio * 100).round();
                final color = tokens.statusForReport(status).fg;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          StatusBadge(status: status),
                          const Spacer(),
                          Text(
                            '$pct% · $count',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
                          backgroundColor: tokens.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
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
