// ============================================================================
// ASPIRA — Layar Beranda Warga (Pemilik: @BadotBae, Issue #6)
// ----------------------------------------------------------------------------
// Adaptif compact (< 600 px), medium (600–839 px) & expanded (>= 840 px),
// selaras dengan FigCraft `03 · Layar Warga` (Obsidian Plum / Pearl Mauve Glass).
// ============================================================================

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/supabase.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/report_repository.dart';
import 'widgets/warga_glass_ui.dart';

enum _BerandaSegment { laporan, progres }

bool _hasDisplayablePhoto(Report report) {
  final isLive = isSupabaseConfigured && !kDemoMode;
  if (!isLive) return true;
  for (final item in report.fotos) {
    final url = item.publicUrl?.trim();
    if (url != null &&
        (url.startsWith('http://') || url.startsWith('https://'))) {
      return true;
    }
  }
  return false;
}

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
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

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
              final featured =
                  _selectedCategory == null && allReports.isNotEmpty
                      ? allReports.first
                      : null;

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

                  final hPad = size.isMedium ? 28.0 : 16.0;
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
                      const SizedBox(height: 20),
                      AnimatedSwitcher(
                        duration: Duration(
                          milliseconds: reduceMotion ? 120 : 240,
                        ),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (currentChild, previousChildren) =>
                            Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                ...previousChildren,
                                ?currentChild,
                              ],
                            ),
                        child: _segment == _BerandaSegment.laporan
                            ? _LaporanFeedColumn(
                                key: const ValueKey('beranda-laporan'),
                                allReports: allReports,
                                filtered: filtered,
                                myReports: myReports,
                                featured: featured,
                                selectedCategory: _selectedCategory,
                                onCategoryChanged: (c) =>
                                    setState(() => _selectedCategory = c),
                              )
                            : _ProgresFeedColumn(
                                key: const ValueKey('beranda-progres'),
                                allReports: allReports,
                                myReports: myReports,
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

class _LaporanFeedColumn extends StatelessWidget {
  const _LaporanFeedColumn({
    required this.allReports,
    required this.filtered,
    required this.myReports,
    required this.featured,
    required this.selectedCategory,
    required this.onCategoryChanged,
    super.key,
  });

  final List<Report> allReports;
  final List<Report> filtered;
  final List<Report> myReports;
  final Report? featured;
  final ReportCategory? selectedCategory;
  final ValueChanged<ReportCategory?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final listItems = selectedCategory == null
        ? (filtered.length > 1 ? filtered.skip(1).toList() : const <Report>[])
        : filtered;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSize(
          duration: Duration(milliseconds: reduceMotion ? 120 : 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: featured != null
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: _FeaturedReportCard(report: featured!),
                )
              : const SizedBox.shrink(),
        ),
        _MyReportsSummary(myReports: myReports),
        const SizedBox(height: 20),
        _NearbySectionHeader(
          title: 'Laporan terbaru di sekitar (${filtered.length})',
          actionLabel: 'Peta',
          onAction: () => context.go(Routes.peta),
        ),
        const SizedBox(height: 10),
        _CategoryFilterBar(
          allReports: allReports,
          selected: selectedCategory,
          onSelected: onCategoryChanged,
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          WargaGlassCard(
            padding: const EdgeInsets.all(20),
            borderRadius: 24,
            child: Column(
              children: [
                const EmptyStateView(
                  title: 'Belum ada laporan di kategori ini',
                  message: 'Pilih kategori lain atau buat laporan baru.',
                ),
                if (selectedCategory != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: const StadiumBorder(),
                      side: BorderSide(color: p.glassBorder),
                      foregroundColor: p.textPrimary,
                    ),
                    onPressed: () => onCategoryChanged(null),
                    child: const Text('Tampilkan semua'),
                  ),
                ],
              ],
            ),
          )
        else if (selectedCategory == null && filtered.length == 1)
          const _ExploreMapStrip(count: 1)
        else
          for (var i = 0; i < listItems.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == listItems.length - 1 ? 0 : 10,
              ),
              child: _CompactReportCard(report: listItems[i]),
            ),
      ],
    );
  }
}

class _ProgresFeedColumn extends StatelessWidget {
  const _ProgresFeedColumn({
    required this.allReports,
    required this.myReports,
    super.key,
  });

  final List<Report> allReports;
  final List<Report> myReports;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MyReportsSummary(myReports: myReports),
        const SizedBox(height: 20),
        Text(
          'Progres laporan di sekitar (${allReports.length})',
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        _RecentProgressFeed(reports: allReports),
      ],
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
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final listItems = selectedCategory == null
        ? (filteredReports.length > 1
              ? filteredReports.skip(1).toList()
              : const <Report>[])
        : filteredReports;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BerandaHeader(
                profile: profile,
                expanded: true,
                notificationCount: myReports.length,
                onOpenNotifications: onOpenNotifications,
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SegmentSwitch(
                          segment: segment,
                          onChanged: onSegmentChanged,
                        ),
                        const SizedBox(height: 20),
                        _MyReportsSummary(myReports: myReports),
                        const SizedBox(height: 20),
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
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: const StadiumBorder(),
                            side: BorderSide(color: p.glassBorder),
                            foregroundColor: p.textPrimary,
                          ),
                          onPressed: () => context.go(Routes.peta),
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: const Text('Buka peta laporan'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 7,
                    child: AnimatedSwitcher(
                      duration: Duration(
                        milliseconds: reduceMotion ? 120 : 240,
                      ),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          ...previousChildren,
                          ?currentChild,
                        ],
                      ),
                      child: segment == _BerandaSegment.progres
                          ? Column(
                              key: const ValueKey('expanded-progres'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Progres laporan di sekitar (${allReports.length})',
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _RecentProgressFeed(reports: allReports),
                              ],
                            )
                          : Column(
                              key: const ValueKey('expanded-laporan'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AnimatedSize(
                                  duration: Duration(
                                    milliseconds: reduceMotion ? 120 : 240,
                                  ),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topCenter,
                                  child: featured != null
                                      ? Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 20,
                                          ),
                                          child: _FeaturedReportCard(
                                            report: featured!,
                                            tall: true,
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                                _NearbySectionHeader(
                                  title:
                                      'Laporan terbaru di sekitar (${filteredReports.length})',
                                  actionLabel: 'Peta',
                                  onAction: () => context.go(Routes.peta),
                                ),
                                const SizedBox(height: 10),
                                _CategoryFilterBar(
                                  allReports: allReports,
                                  selected: selectedCategory,
                                  onSelected: onCategoryChanged,
                                ),
                                const SizedBox(height: 12),
                                if (filteredReports.isEmpty)
                                  WargaGlassCard(
                                    padding: const EdgeInsets.all(20),
                                    borderRadius: 24,
                                    child: Column(
                                      children: [
                                        const EmptyStateView(
                                          title:
                                              'Belum ada laporan di kategori ini',
                                          message:
                                              'Pilih kategori lain atau buat laporan baru.',
                                        ),
                                        if (selectedCategory != null) ...[
                                          const SizedBox(height: 12),
                                          OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 48),
                                              shape: const StadiumBorder(),
                                              side: BorderSide(
                                                color: p.glassBorder,
                                              ),
                                              foregroundColor: p.textPrimary,
                                            ),
                                            onPressed: () =>
                                                onCategoryChanged(null),
                                            child: const Text(
                                              'Tampilkan semua',
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  )
                                else if (selectedCategory == null &&
                                    filteredReports.length == 1)
                                  const _ExploreMapStrip(count: 1)
                                else
                                  for (var i = 0; i < listItems.length; i++)
                                    Padding(
                                      padding: EdgeInsets.only(
                                        bottom:
                                            i == listItems.length - 1 ? 0 : 10,
                                      ),
                                      child: _CompactReportCard(
                                        report: listItems[i],
                                      ),
                                    ),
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
    final name = profile?.nama ?? 'Warga';
    final firstName = name.split(' ').first;
    final greeting = expanded ? 'Selamat datang, $name' : 'Halo, $firstName';
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Row(
      children: [
        WargaInitialsAvatar(
          name: name,
          avatarUrl: profile?.avatarUrl,
          size: 46,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 13,
                    color: p.textMuted,
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      'Desa Cantilan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textMuted, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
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
        Tooltip(
          message: 'Ganti tema',
          child: Material(
            color: p.glass,
            shape: CircleBorder(side: BorderSide(color: p.glassBorder)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => ref
                  .read(themeModeProvider.notifier)
                  .toggleLightDark(Theme.of(context).brightness),
              child: SizedBox(
                width: 48,
                height: 48,
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: reduceMotion ? 100 : 240),
                  transitionBuilder: (child, anim) => reduceMotion
                      ? FadeTransition(opacity: anim, child: child)
                      : RotationTransition(
                          turns: Tween<double>(
                            begin: 0.78,
                            end: 1.0,
                          ).animate(anim),
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                  child: Icon(
                    p.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    key: ValueKey(p.isDark),
                    size: 21,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ),
          ),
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
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = Duration(milliseconds: reduceMotion ? 120 : 240);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: p.glass,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.glassBorder),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final thumbWidth = constraints.maxWidth / 2;
            return Stack(
              children: [
                AnimatedAlign(
                  alignment: segment == _BerandaSegment.laporan
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: IgnorePointer(
                    child: Container(
                      width: thumbWidth,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: p.glassStrong,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.glassBorder),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in const [
                        (
                          _BerandaSegment.laporan,
                          'Laporan',
                          Icons.article_outlined,
                        ),
                        (
                          _BerandaSegment.progres,
                          'Progres',
                          Icons.timeline_rounded,
                        ),
                      ])
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                if (segment != item.$1) {
                                  HapticFeedback.selectionClick();
                                  onChanged(item.$1);
                                }
                              },
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      item.$3,
                                      size: 16,
                                      color: segment == item.$1
                                          ? p.textPrimary
                                          : p.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: AnimatedDefaultTextStyle(
                                        duration: duration,
                                        curve: Curves.easeOutCubic,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: segment == item.$1
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: segment == item.$1
                                              ? p.textPrimary
                                              : p.textMuted,
                                        ),
                                        child: Text(item.$2),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeroStageBar extends StatelessWidget {
  const _HeroStageBar({required this.stageNumber});

  final int stageNumber;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= 4; i++) ...[
          if (i > 1) const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= stageNumber
                    ? Colors.white.withValues(alpha: 0.92)
                    : Colors.white.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
      ],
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
    final hasPhoto = _hasDisplayablePhoto(report);
    final gradColors = categoryGradient(report.kategori);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () => context.go(Routes.detailLaporan(report.id)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: SizedBox(
            height: tall ? 248 : 214,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasPhoto)
                  ReportPhotoImage(report: report, fit: BoxFit.cover)
                else
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradColors,
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 28, right: 20),
                        child: Icon(
                          categoryIcon(report.kategori),
                          size: 84,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x40120C18),
                        Color(0x80160F1E),
                        Color(0xEA140D1C),
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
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
                                color: Colors.black.withValues(alpha: 0.36),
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
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '+${report.jumlahDukungan}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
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
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _HeroStageBar(stageNumber: _stageNumber),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tahap $_stageNumber dari 4',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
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

class _NearbySectionHeader extends StatelessWidget {
  const _NearbySectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onAction,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel,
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
        ),
      ],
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
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final items = <(ReportCategory?, String)>[
      (null, 'Semua'),
      for (final c in ReportCategory.values) (c, c.shortLabel),
    ];

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          final active = selected == item.$1;
          return Center(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(item.$1);
                },
                child: AnimatedContainer(
                  duration: Duration(milliseconds: reduceMotion ? 100 : 200),
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: ShapeDecoration(
                    color: active ? p.accentContainer : p.glass,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: active ? p.accent : p.glassBorder,
                        width: active ? 1.2 : 1,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.$2,
                        style: TextStyle(
                          color: active ? p.onAccentContainer : p.textMuted,
                          fontSize: 13,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_countFor(item.$1)}',
                        style: TextStyle(
                          color: active
                              ? p.onAccentContainer
                              : p.textMuted.withValues(alpha: 0.78),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ExploreMapStrip extends StatelessWidget {
  const _ExploreMapStrip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 22,
      onTap: () => context.go(Routes.peta),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.accentContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.map_outlined,
              size: 22,
              color: p.onAccentContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 1
                      ? 'Semua laporan sekitar sudah tampil di sorotan'
                      : 'Jelajahi sebaran laporan warga',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Buka peta sebaran',
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
        ],
      ),
    );
  }
}

class _ReportThumb extends StatelessWidget {
  const _ReportThumb({
    required this.report,
    required this.size,
    required this.radius,
  });

  final Report report;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _hasDisplayablePhoto(report);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: hasPhoto
          ? ReportPhotoImage(report: report, width: size, height: size)
          : Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: categoryGradient(report.kategori),
                ),
              ),
              child: Icon(
                categoryIcon(report.kategori),
                size: size * 0.42,
                color: Colors.white.withValues(alpha: 0.88),
              ),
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
          _ReportThumb(report: report, size: 60, radius: 16),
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
                const SizedBox(height: 3),
                Text(
                  '${report.alamat ?? report.deskripsi} · '
                  '${formatRelativeId(report.diperbaruiPada)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      size: 13,
                      color: p.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${report.jumlahDukungan}',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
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

  int _countForBucket(ReportStatus bucket) {
    if (bucket == ReportStatus.diproses) {
      return myReports
          .where(
            (r) =>
                r.status == ReportStatus.diverifikasi ||
                r.status == ReportStatus.diproses,
          )
          .length;
    }
    return myReports.where((r) => r.status == bucket).length;
  }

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
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.go(Routes.laporanSaya),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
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
                          constraints: const BoxConstraints(minHeight: 72),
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
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${_countForBucket(st)}',
                                style: TextStyle(
                                  color: valueColor,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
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
      return const WargaGlassCard(
        padding: EdgeInsets.all(20),
        borderRadius: 24,
        child: EmptyStateView(
          title: 'Belum ada pembaruan progres',
          message: 'Status laporan terbaru akan muncul di sini.',
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == entries.length - 1 ? 0 : 10),
            child: Builder(
              builder: (context) {
                final pair = entries[i];
                return WargaGlassCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 22,
                  roseTint: pair.$2.status == ReportStatus.diproses,
                  onTap: () => context.go(Routes.detailLaporan(pair.$1.id)),
                  child: Row(
                    children: [
                      _ReportThumb(report: pair.$1, size: 64, radius: 16),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: StatusBadge(status: pair.$2.status),
                                ),
                                if (pair.$1.kode != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    pair.$1.kode!,
                                    style: TextStyle(
                                      color: p.textMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              pair.$1.kategori.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${pair.$2.catatan ?? pair.$1.alamat ?? pair.$1.deskripsi} · '
                              '${formatRelativeId(pair.$2.dibuatPada)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
