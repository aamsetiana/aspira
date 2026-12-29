// ============================================================================
// ASPIRA — Dasbor Admin (Terhubung Penuh ke Repository Rill)
// ----------------------------------------------------------------------------
// Menampilkan KPI laporan, distribusi status & kategori, ringkasan aspirasi,
// serta antrean laporan aktif yang siap ditindaklanjuti langsung.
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
import '../../auth/data/auth_repository.dart';
import '../../reports/data/report_repository.dart';
import 'widgets/ubah_status_dialog.dart';

class DasborAdminPage extends ConsumerWidget {
  const DasborAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final profile = ref.watch(currentProfileProvider);
    final reportsAsync = ref.watch(reportsListProvider);
    final aspirationsAsync =
        ref.watch(aspirationsListProvider(AspirationSort.terbaru));

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Dasbor Admin')),
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          child: reportsAsync.when(
            loading: () => const LoadingView(message: 'Memuat data dasbor...'),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat dasbor: $e',
              onRetry: () => ref.invalidate(reportsListProvider),
            ),
            data: (reports) {
              final aspirations = aspirationsAsync.value ?? const <Aspiration>[];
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
              final queue = reports
                  .where(
                    (r) =>
                        r.status == ReportStatus.menunggu ||
                        r.status == ReportStatus.diverifikasi ||
                        r.status == ReportStatus.diproses,
                  )
                  .take(5)
                  .toList();

              return ResponsiveBuilder(
                builder: (context, size) {
                  final wide = size.isExpanded;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _AdminGreetingCard(
                              profile: profile,
                              waitingCount: waiting,
                            ),
                            const SizedBox(height: 20),
                            _KpiGrid(
                              wide: wide,
                              total: reports.length,
                              waiting: waiting,
                              active: active,
                              done: done,
                              donePercent: donePercent,
                            ),
                            const SizedBox(height: 20),
                            if (wide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: _DistributionCard(reports: reports),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    flex: 5,
                                    child: _AspirationSummaryCard(
                                      aspirations: aspirations,
                                      loading: aspirationsAsync.isLoading,
                                      onManage: () =>
                                          context.go(Routes.adminAspirasi),
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              _DistributionCard(reports: reports),
                              const SizedBox(height: 16),
                              _AspirationSummaryCard(
                                aspirations: aspirations,
                                loading: aspirationsAsync.isLoading,
                                onManage: () =>
                                    context.go(Routes.adminAspirasi),
                              ),
                            ],
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Antrean Laporan Terbaru',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      context.go(Routes.adminLaporan),
                                  child: const Text('Kelola Semua'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (queue.isEmpty)
                              const AspiraGlassCard(
                                child: EmptyStateView(
                                  icon: Icons.inbox_outlined,
                                  title: 'Belum ada antrean aktif',
                                  message:
                                      'Laporan warga yang menunggu verifikasi atau sedang diproses akan muncul di sini.',
                                ),
                              )
                            else
                              Column(
                                children: [
                                  for (final report in queue)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: AspiraGlassCard(
                                        padding: const EdgeInsets.all(16),
                                        onTap: () => showUbahStatusDialog(
                                          context,
                                          report: report,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: tokens.accentContainer,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Icon(
                                                _adminCategoryIcon(
                                                  report.kategori,
                                                ),
                                                size: 22,
                                                color: tokens.onAccentContainer,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '${report.kode ?? report.id} · ${report.kategori.label}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: tokens.textPrimary,
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    report.alamat ??
                                                        report.deskripsi,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: tokens.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            StatusBadge(status: report.status),
                                          ],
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

class _AdminGreetingCard extends StatelessWidget {
  const _AdminGreetingCard({
    required this.profile,
    required this.waitingCount,
  });

  final Profile? profile;
  final int waitingCount;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final name = profile?.nama ?? 'Admin';
    final email = profile?.email;

    return AspiraGlassCard(
      roseTint: true,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.admin_panel_settings_rounded,
              color: tokens.onAccent,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.accentContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Admin',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.onAccentContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  email != null && email.isNotEmpty
                      ? '$email · $waitingCount laporan menunggu'
                      : '$waitingCount laporan menunggu tindak lanjut',
                  style: TextStyle(
                    fontSize: 13,
                    color: tokens.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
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
  });

  final bool wide;
  final int total;
  final int waiting;
  final int active;
  final int done;
  final int donePercent;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final items = [
      _KpiItem(
        label: 'Total Laporan',
        value: '$total',
        sub: 'Semua status',
        dotColor: tokens.accent,
      ),
      _KpiItem(
        label: 'Menunggu',
        value: '$waiting',
        sub: 'Perlu verifikasi',
        dotColor: tokens.statusMenunggu.fg,
      ),
      _KpiItem(
        label: 'Diproses',
        value: '$active',
        sub: 'Diverifikasi & jalan',
        dotColor: tokens.statusDiproses.fg,
      ),
      _KpiItem(
        label: 'Selesai',
        value: '$done',
        sub: '$donePercent% tuntas',
        dotColor: tokens.statusSelesai.fg,
      ),
    ];

    if (wide) {
      return Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: _KpiCard(item: items[i])),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _KpiCard(item: items[0])),
            const SizedBox(width: 12),
            Expanded(child: _KpiCard(item: items[1])),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _KpiCard(item: items[2])),
            const SizedBox(width: 12),
            Expanded(child: _KpiCard(item: items[3])),
          ],
        ),
      ],
    );
  }
}

class _KpiItem {
  const _KpiItem({
    required this.label,
    required this.value,
    required this.sub,
    required this.dotColor,
  });

  final String label;
  final String value;
  final String sub;
  final Color dotColor;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.item});

  final _KpiItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return AspiraGlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: item.dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.label,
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
          const SizedBox(height: 8),
          Text(
            item.value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.sub,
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

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final total = reports.isEmpty ? 1 : reports.length;

    return AspiraGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribusi Status & Kategori',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          for (final status in ReportStatus.values) ...[
            Builder(
              builder: (context) {
                final count =
                    reports.where((r) => r.status == status).length;
                final ratio = reports.isEmpty ? 0.0 : count / total;
                final color = tokens.statusForReport(status).fg;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              status.label,
                              style: TextStyle(
                                fontSize: 13,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '$count',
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
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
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
          const Divider(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              for (final cat in ReportCategory.values)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.glassStrong,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tokens.glassBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _adminCategoryIcon(cat),
                        size: 14,
                        color: tokens.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${cat.shortLabel}: ${reports.where((r) => r.kategori == cat).length}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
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

class _AspirationSummaryCard extends StatelessWidget {
  const _AspirationSummaryCard({
    required this.aspirations,
    required this.loading,
    required this.onManage,
  });

  final List<Aspiration> aspirations;
  final bool loading;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final reviewed = aspirations
        .where((a) => a.status == AspirationStatus.ditinjau)
        .length;
    final accepted = aspirations
        .where((a) => a.status == AspirationStatus.diterima)
        .length;

    return AspiraGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ringkasan Aspirasi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (loading && aspirations.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else ...[
            _SummaryRow(
              label: 'Total usulan masuk',
              value: '${aspirations.length}',
              dotColor: tokens.accent,
            ),
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Ditinjau',
              value: '$reviewed',
              dotColor: tokens.statusMenunggu.fg,
            ),
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Diterima',
              value: '$accepted',
              dotColor: tokens.statusSelesai.fg,
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.forum_outlined, size: 18),
            label: const Text('Kelola Aspirasi'),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.dotColor,
  });

  final String label;
  final String value;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: tokens.textMuted),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

IconData _adminCategoryIcon(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => Icons.route_rounded,
  ReportCategory.lampuMati => Icons.lightbulb_outline_rounded,
  ReportCategory.sampah => Icons.delete_outline_rounded,
};
