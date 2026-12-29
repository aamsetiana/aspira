// ============================================================================
// ASPIRA — Layar Beranda Warga (Pemilik: @BadotBae, Issue #6)
// ----------------------------------------------------------------------------
// Adaptif compact (< 600 px), medium (600–839 px) & expanded (>= 840 px),
// selaras dengan FigCraft `03 · Layar Warga` (Obsidian Plum / Pearl Mauve Glass).
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/report_repository.dart';
import 'widgets/warga_glass_ui.dart';

enum _BerandaSegment { laporan, progres }

class BerandaPage extends ConsumerStatefulWidget {
  const BerandaPage({super.key});

  @override
  ConsumerState<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends ConsumerState<BerandaPage> {
  _BerandaSegment _segment = _BerandaSegment.laporan;
  ReportCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsListProvider);
    final myReportsAsync = ref.watch(myReportsProvider);
    final profile = ref.watch(currentProfileProvider);
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: reportsAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat laporan: $e',
              onRetry: () => ref.invalidate(reportsListProvider),
            ),
            data: (allReports) {
              final myReports = myReportsAsync.value ?? const <Report>[];
              final filtered = _selectedCategory == null
                  ? allReports
                  : allReports
                        .where((r) => r.kategori == _selectedCategory)
                        .toList();
              final featured = filtered.isNotEmpty
                  ? filtered.first
                  : (allReports.isNotEmpty ? allReports.first : null);
              final secondary = filtered.length > 1 ? filtered[1] : null;
              final tail = filtered.length > 2
                  ? filtered.skip(2).toList()
                  : const <Report>[];

              return ResponsiveBuilder(
                builder: (context, size) {
                  if (size.isExpanded) {
                    return _ExpandedBeranda(
                      profile: profile,
                      segment: _segment,
                      onSegmentChanged: (s) => setState(() => _segment = s),
                      selectedCategory: _selectedCategory,
                      onCategoryChanged: (c) =>
                          setState(() => _selectedCategory = c),
                      allReports: allReports,
                      filteredReports: filtered,
                      myReports: myReports,
                      featured: featured,
                      onOpenNotifications: () =>
                          openNotificationsPage(context, myReports),
                    );
                  }

                  final hPad = size.isMedium ? 32.0 : 16.0;
                  final bPad = size.isCompact ? 108.0 : 32.0;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(hPad, 12, hPad, bPad),
                    children: [
                      _BerandaHeader(
                        profile: profile,
                        expanded: false,
                        notificationCount: myReports.length,
                        onOpenNotifications: () =>
                            openNotificationsPage(context, myReports),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: _SegmentSwitch(
                          segment: _segment,
                          onChanged: (s) => setState(() => _segment = s),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const EmergencyNoticeBanner(),
                      const SizedBox(height: 14),
                      if (_segment == _BerandaSegment.laporan) ...[
                        if (featured != null) ...[
                          _FeaturedReportCard(report: featured),
                          const SizedBox(height: 18),
                        ],
                        Text(
                          'Laporan terbaru di sekitar (${filtered.length})',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _CategoryFilterBar(
                          allReports: allReports,
                          selected: _selectedCategory,
                          onSelected: (c) =>
                              setState(() => _selectedCategory = c),
                        ),
                        const SizedBox(height: 14),
                        if (filtered.isEmpty)
                          const EmptyStateView(
                            title: 'Belum ada laporan di kategori ini',
                            message:
                                'Pilih kategori lain atau buat laporan baru.',
                          )
                        else ...[
                          if (secondary != null) ...[
                            _NearbyPhotoFeatureCard(report: secondary),
                            const SizedBox(height: 18),
                          ],
                          _MyReportsSummary(myReports: myReports),
                          const SizedBox(height: 12),
                          for (final report
                              in (tail.isNotEmpty
                                  ? tail
                                  : [
                                      if (secondary == null && featured != null)
                                        featured,
                                    ]))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CompactReportCard(report: report),
                            ),
                        ],
                      ] else ...[
                        _MyReportsSummary(myReports: myReports),
                        const SizedBox(height: 16),
                        Text(
                          'Laporan terbaru di sekitar (${allReports.length})',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _RecentProgressFeed(reports: allReports),
                      ],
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

class _ExpandedBeranda extends StatelessWidget {
  const _ExpandedBeranda({
    required this.profile,
    required this.segment,
    required this.onSegmentChanged,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.allReports,
    required this.filteredReports,
    required this.myReports,
    required this.featured,
    required this.onOpenNotifications,
  });

  final Profile? profile;
  final _BerandaSegment segment;
  final ValueChanged<_BerandaSegment> onSegmentChanged;
  final ReportCategory? selectedCategory;
  final ValueChanged<ReportCategory?> onCategoryChanged;
  final List<Report> allReports;
  final List<Report> filteredReports;
  final List<Report> myReports;
  final Report? featured;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
      children: [
        _BerandaHeader(
          profile: profile,
          expanded: true,
          notificationCount: myReports.length,
          onOpenNotifications: onOpenNotifications,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SegmentSwitch(segment: segment, onChanged: onSegmentChanged),
                  const SizedBox(height: 14),
                  const EmergencyNoticeBanner(),
                  const SizedBox(height: 14),
                  _MyReportsSummary(myReports: myReports),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => context.go(Routes.lapor),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Buat laporan baru'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (featured != null &&
                      segment == _BerandaSegment.laporan) ...[
                    _FeaturedReportCard(report: featured!, tall: true),
                    const SizedBox(height: 16),
                  ],
                  _CategoryFilterBar(
                    allReports: allReports,
                    selected: selectedCategory,
                    onSelected: onCategoryChanged,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Laporan terbaru di sekitar (${filteredReports.length})',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (segment == _BerandaSegment.progres)
                    _RecentProgressFeed(reports: allReports)
                  else
                    for (final report in filteredReports)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _CompactReportCard(report: report),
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

class _BerandaHeader extends ConsumerWidget {
  const _BerandaHeader({
    required this.profile,
    required this.expanded,
    required this.notificationCount,
    required this.onOpenNotifications,
  });

  final Profile? profile;
  final bool expanded;
  final int notificationCount;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WargaPalette.of(context);
    final name = profile?.nama ?? 'Sari Wulandari';
    final firstName = name.split(' ').first;
    final greeting = expanded ? 'Selamat pagi, $name' : 'Halo, $firstName';

    return Row(
      children: [
        WargaInitialsAvatar(name: name, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Desa Cantilan',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: expanded ? 22 : 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        WargaGlassIconButton(
          icon: p.isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          tooltip: 'Ganti tema',
          onPressed: () => ref
              .read(themeModeProvider.notifier)
              .toggleLightDark(Theme.of(context).brightness),
        ),
        const SizedBox(width: 8),
        WargaGlassIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifikasi',
          badgeCount: notificationCount,
          onPressed: onOpenNotifications,
        ),
      ],
    );
  }
}

class _SegmentSwitch extends StatelessWidget {
  const _SegmentSwitch({required this.segment, required this.onChanged});

  final _BerandaSegment segment;
  final ValueChanged<_BerandaSegment> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Container(
      width: 240,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.glassBorder),
      ),
      child: Row(
        children: [
          for (final item in const [
            (_BerandaSegment.laporan, 'Laporan'),
            (_BerandaSegment.progres, 'Progres'),
          ])
            Expanded(
              child: Material(
                color: segment == item.$1 ? p.glassStrong : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onChanged(item.$1),
                  child: Container(
                    height: 38,
                    alignment: Alignment.center,
                    decoration: segment == item.$1
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.glassBorder),
                          )
                        : null,
                    child: Text(
                      item.$2,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: segment == item.$1
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: segment == item.$1 ? p.textPrimary : p.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeaturedReportCard extends StatelessWidget {
  const _FeaturedReportCard({required this.report, this.tall = false});

  final Report report;
  final bool tall;

  int get _stageNumber => switch (report.status) {
    ReportStatus.menunggu => 1,
    ReportStatus.diverifikasi => 2,
    ReportStatus.diproses => 3,
    ReportStatus.selesai => 4,
    ReportStatus.ditolak => 1,
  };

  @override
  Widget build(BuildContext context) {
    final statusColor = StatusColors.forStatus(report.status);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => context.go(Routes.detailLaporan(report.id)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            height: tall ? 250 : 212,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ReportPhotoImage(report: report, fit: BoxFit.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0x55120C18),
                        const Color(0x88160F1E),
                        const Color(0xE6140D1C),
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.38),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.favorite_border_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '+${report.jumlahDukungan}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: statusColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      report.status.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF1A1420),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        report.kategori.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${report.alamat ?? report.deskripsi}'
                              '${report.kode != null ? ' · ${report.kode}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tahap $_stageNumber dari 4',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Lihat detail',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ],
                      ),
                    ],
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

class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({
    required this.allReports,
    required this.selected,
    required this.onSelected,
  });

  final List<Report> allReports;
  final ReportCategory? selected;
  final ValueChanged<ReportCategory?> onSelected;

  int _countFor(ReportCategory? cat) {
    if (cat == null) return allReports.length;
    return allReports.where((r) => r.kategori == cat).length;
  }

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final items = <(ReportCategory?, String)>[
      (null, 'Semua'),
      for (final c in ReportCategory.values) (c, c.shortLabel),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in items) ...[
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onSelected(item.$1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.$2,
                      style: TextStyle(
                        color: selected == item.$1
                            ? p.textPrimary
                            : p.textMuted,
                        fontSize: 14,
                        fontWeight: selected == item.$1
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_countFor(item.$1)}',
                      style: TextStyle(
                        color: selected == item.$1
                            ? p.textPrimary
                            : p.textMuted.withValues(alpha: 0.72),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

class _NearbyPhotoFeatureCard extends StatelessWidget {
  const _NearbyPhotoFeatureCard({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => context.go(Routes.detailLaporan(report.id)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: ReportPhotoImage(
              report: report,
              width: 128,
              height: 128,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(status: report.status),
                const SizedBox(height: 8),
                Text(
                  report.kategori.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${report.alamat ?? report.deskripsi} · '
                  '${formatRelativeId(report.diperbaruiPada)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => context.go(Routes.peta),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Lihat di peta',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: p.textPrimary,
                        ),
                      ],
                    ),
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

class _CompactReportCard extends StatelessWidget {
  const _CompactReportCard({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 22,
      onTap: () => context.go(Routes.detailLaporan(report.id)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: ReportPhotoImage(
              report: report,
              width: 52,
              height: 52,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.kategori.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${report.alamat ?? report.deskripsi} · '
                  '${report.status.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(status: report.status),
        ],
      ),
    );
  }
}

class _MyReportsSummary extends StatelessWidget {
  const _MyReportsSummary({required this.myReports});

  final List<Report> myReports;

  int _count(ReportStatus status) =>
      myReports.where((r) => r.status == status).length;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    const statuses = [
      ReportStatus.menunggu,
      ReportStatus.diproses,
      ReportStatus.selesai,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Laporan saya',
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
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => context.go(Routes.laporanSaya),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat semua',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: p.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < statuses.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final st = statuses[i];
                    final stColor = StatusColors.forStatus(st);
                    final tintedBg = st == ReportStatus.menunggu
                        ? p.glass
                        : stColor.withValues(alpha: p.isDark ? 0.16 : 0.12);
                    final tintedBorder = st == ReportStatus.menunggu
                        ? p.glassBorder
                        : stColor.withValues(alpha: 0.35);
                    final valueColor = st == ReportStatus.menunggu
                        ? p.textPrimary
                        : (p.isDark
                              ? Color.lerp(stColor, Colors.white, 0.35)!
                              : stColor);

                    return Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => context.go(Routes.laporanSaya),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: tintedBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: tintedBorder),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${_count(st)}',
                                style: TextStyle(
                                  color: valueColor,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: valueColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      st.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: valueColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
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
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _RecentProgressFeed extends StatelessWidget {
  const _RecentProgressFeed({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final entries = <(Report, StatusHistoryEntry)>[
      for (final r in reports)
        if (r.riwayatStatus.isNotEmpty) (r, r.riwayatStatus.last),
    ]..sort((a, b) => b.$2.dibuatPada.compareTo(a.$2.dibuatPada));

    if (entries.isEmpty) {
      return const EmptyStateView(
        title: 'Belum ada pembaruan progres',
        message: 'Status laporan terbaru akan muncul di sini.',
      );
    }

    return Column(
      children: [
        for (final pair in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: WargaGlassCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 24,
              roseTint: pair.$2.status == ReportStatus.diproses,
              onTap: () => context.go(Routes.detailLaporan(pair.$1.id)),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ReportPhotoImage(
                      report: pair.$1,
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
                            Flexible(child: StatusBadge(status: pair.$2.status)),
                            const SizedBox(width: 8),
                            if (pair.$1.kode != null)
                              Text(
                                pair.$1.kode!,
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
                          pair.$1.kategori.label,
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
                          '${pair.$2.catatan ?? pair.$1.alamat ?? pair.$1.deskripsi} · '
                          '${formatRelativeId(pair.$2.dibuatPada)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}


