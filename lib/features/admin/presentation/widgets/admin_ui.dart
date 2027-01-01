// ============================================================================
// ASPIRA — Komponen UI Panel Admin Bersama (selaras FigCraft 04 · Layar Admin)
// ----------------------------------------------------------------------------
// Seluruh data berasal dari provider repository rill tanpa data dummy,
// tanpa akses filesystem langsung, dan tanpa SDK backend di lapisan UI.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/breakpoints.dart';
import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../aspirations/data/aspiration_repository.dart';
import '../../../reports/data/report_repository.dart';
import 'ubah_status_dialog.dart';

/// Dua huruf inisial untuk avatar petugas (fallback `'AD'`).
String adminInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'AD';
  if (parts.length == 1) {
    final word = parts.first;
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

/// Waktu relatif ringkas berbahasa Indonesia untuk tabel/kartu admin.
String formatAdminRelativeTime(DateTime dateTime) {
  final diff = DateTime.now().difference(dateTime);
  if (diff.isNegative || diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt';
  if (diff.inHours < 24) return '${diff.inHours} jam';
  if (diff.inDays < 30) return '${diff.inDays} hari';
  final months = diff.inDays ~/ 30;
  if (months < 12) return '$months bln';
  return '${diff.inDays ~/ 365} thn';
}

/// Ikon kategori laporan yang konsisten di seluruh Panel Admin.
IconData adminCategoryIcon(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => Icons.route_rounded,
  ReportCategory.lampuMati => Icons.lightbulb_outline_rounded,
  ReportCategory.sampah => Icons.delete_outline_rounded,
  ReportCategory.drainase => Icons.water_drop_outlined,
  ReportCategory.fasilitasUmum => Icons.domain_rounded,
  ReportCategory.lainnya => Icons.category_outlined,
};

/// Tab kompak pada layar `< 600 px` untuk berpindah cepat antara Laporan & Aspirasi.
enum AdminCompactTab { laporan, aspirasi }

/// Label seksi kecil huruf kapital (12 px sesuai batas minimum aksesibilitas).
class AdminSectionLabel extends StatelessWidget {
  const AdminSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: tokens.textMuted,
      ),
    );
  }
}

/// Tombol ikon kaca bulat berukuran 48×48 dp.
class AdminGlassIconButton extends StatelessWidget {
  const AdminGlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 48,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: tokens.glassStrong,
        shape: CircleBorder(side: BorderSide(color: tokens.glassBorder)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 20, color: tokens.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// Header halaman Panel Admin: judul + subjudul di kiri, toggle tema & pencarian di kanan.
class AdminPageHeader extends ConsumerWidget {
  const AdminPageHeader({
    required this.title,
    required this.subtitle,
    this.compact = false,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 24 : 28,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.6,
                  height: 1.15,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminGlassIconButton(
              icon: isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              tooltip: 'Ganti mode tampilan',
              onPressed: () => ref
                  .read(themeModeProvider.notifier)
                  .toggleLightDark(brightness),
            ),
            const SizedBox(width: 8),
            AdminGlassIconButton(
              icon: Icons.search_rounded,
              tooltip: 'Pencarian cepat admin',
              onPressed: () => showAdminQuickSearchDialog(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// Navigasi segmen kaca `Laporan | Aspirasi` pada layar `< 600 px`.
class AdminCompactTabBar extends StatelessWidget {
  const AdminCompactTabBar({required this.active, super.key});

  final AdminCompactTab active;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _CompactSegmentItem(
              label: 'Laporan',
              selected: active == AdminCompactTab.laporan,
              onTap: () {
                if (active != AdminCompactTab.laporan) {
                  GoRouter.maybeOf(context)?.go(Routes.adminLaporan);
                }
              },
            ),
          ),
          Expanded(
            child: _CompactSegmentItem(
              label: 'Aspirasi',
              selected: active == AdminCompactTab.aspirasi,
              onTap: () {
                if (active != AdminCompactTab.aspirasi) {
                  GoRouter.maybeOf(context)?.go(Routes.adminAspirasi);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactSegmentItem extends StatelessWidget {
  const _CompactSegmentItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Material(
      color: selected ? tokens.accent : Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? tokens.onAccent : tokens.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pil filter stadium dengan area sentuh minimal 48 dp dan dukungan titik status.
class AdminFilterPill extends StatelessWidget {
  const AdminFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
    super.key,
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
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? tokens.onAccent : tokens.textPrimary,
                    ),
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

/// Tabel kaca berbaris zebra untuk Panel Admin pada lebar konten `>= 760 px`.
class AdminReportTable extends StatelessWidget {
  const AdminReportTable({
    required this.reports,
    required this.onAction,
    super.key,
  });

  final List<Report> reports;
  final ValueChanged<Report> onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final zebra = tokens.isDark
        ? const Color(0x0BFFFFFF)
        : const Color(0x0A5B3A63);

    return AspiraGlassCard(
      padding: EdgeInsets.zero,
      borderRadius: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            child: Row(
              children: [
                Expanded(flex: 20, child: _headerCell('Pelapor', tokens)),
                const SizedBox(width: 10),
                Expanded(flex: 14, child: _headerCell('Kategori', tokens)),
                const SizedBox(width: 10),
                Expanded(flex: 22, child: _headerCell('Lokasi', tokens)),
                const SizedBox(width: 10),
                SizedBox(width: 132, child: _headerCell('Status', tokens)),
                const SizedBox(width: 10),
                SizedBox(width: 72, child: _headerCell('Waktu', tokens)),
                const SizedBox(width: 10),
                SizedBox(
                  width: 88,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _headerCell('Aksi', tokens),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: tokens.glassBorder),
          for (var i = 0; i < reports.length; i++) ...[
            if (i > 0) Divider(height: 1, color: tokens.glassBorder),
            _ReportTableRow(
              report: reports[i],
              background: i.isOdd ? zebra : Colors.transparent,
              onAction: () => onAction(reports[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _headerCell(String label, AspiraThemeTokens tokens) {
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: tokens.textMuted,
      ),
    );
  }
}

class _ReportTableRow extends StatelessWidget {
  const _ReportTableRow({
    required this.report,
    required this.background,
    required this.onAction,
  });

  final Report report;
  final Color background;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final isFinal = report.status.isFinal;

    return Material(
      color: background,
      child: InkWell(
        onTap: onAction,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.pelaporDisamarkan ?? 'Warga',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      '${report.kode ?? report.id}'
                      '${report.fotos.isNotEmpty ? ' · ${report.fotos.length} foto' : ''}',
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
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 14,
                child: Text(
                  report.kategori.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: tokens.textPrimary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 22,
                child: Text(
                  report.alamat ?? report.deskripsi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: tokens.textMuted),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 132,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(status: report.status),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 72,
                child: Text(
                  formatAdminRelativeTime(report.dibuatPada),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: tokens.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 88,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: isFinal ? tokens.glass : tokens.glassStrong,
                    shape: StadiumBorder(
                      side: BorderSide(color: tokens.glassBorder),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: onAction,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 72,
                          minHeight: 48,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              isFinal ? 'Detail' : 'Tinjau',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu laporan kaca kompak untuk lebar konten `< 760 px`.
class AdminCompactReportCard extends StatelessWidget {
  const AdminCompactReportCard({
    required this.report,
    required this.onAction,
    this.highlight = false,
    super.key,
  });

  final Report report;
  final VoidCallback onAction;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final isFinal = report.status.isFinal;

    return AspiraGlassCard(
      roseTint: highlight,
      borderRadius: 24,
      padding: const EdgeInsets.all(16),
      onTap: onAction,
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
                child: Icon(
                  adminCategoryIcon(report.kategori),
                  size: 20,
                  color: tokens.onAccentContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${report.kode ?? report.id} · ${report.kategori.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${report.alamat ?? report.deskripsi} · ${formatAdminRelativeTime(report.dibuatPada)}',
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pelapor: ${report.pelaporDisamarkan ?? 'Warga'}'
                  '${report.fotos.isNotEmpty ? ' · ${report.fotos.length} foto' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: tokens.textMuted),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: isFinal ? tokens.glass : tokens.glassStrong,
                shape: StadiumBorder(
                  side: BorderSide(color: tokens.glassBorder),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onAction,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          isFinal ? 'Lihat detail' : 'Tinjau aduan',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Object? _activeQuickSearchToken;
WeakReference<NavigatorState>? _activeQuickSearchNavigator;

bool _hasActiveQuickSearchDialog() {
  if (_activeQuickSearchToken == null) return false;
  final nav = _activeQuickSearchNavigator?.target;
  if (nav == null || !nav.mounted) {
    _activeQuickSearchToken = null;
    _activeQuickSearchNavigator = null;
    return false;
  }
  return true;
}

/// Membuka modal pencarian cepat Admin untuk mencari laporan & aspirasi rill.
Future<void> showAdminQuickSearchDialog(BuildContext context) async {
  if (_hasActiveQuickSearchDialog()) return;
  final token = Object();
  _activeQuickSearchToken = token;
  _activeQuickSearchNavigator = WeakReference(
    Navigator.of(context, rootNavigator: true),
  );
  final parentContext = context;
  Report? selectedReport;
  try {
    selectedReport = await showDialog<Report>(
      context: context,
      builder: (_) => _AdminQuickSearchDialog(
        parentContext: parentContext,
        instanceToken: token,
      ),
    );
  } finally {
    if (identical(_activeQuickSearchToken, token)) {
      _activeQuickSearchToken = null;
      _activeQuickSearchNavigator = null;
    }
  }
  if (selectedReport != null && context.mounted) {
    await showUbahStatusDialog(context, report: selectedReport);
  }
}

class _AdminQuickSearchDialog extends ConsumerStatefulWidget {
  const _AdminQuickSearchDialog({
    required this.parentContext,
    required this.instanceToken,
  });

  final BuildContext parentContext;
  final Object instanceToken;

  @override
  ConsumerState<_AdminQuickSearchDialog> createState() =>
      _AdminQuickSearchDialogState();
}

class _AdminQuickSearchDialogState
    extends ConsumerState<_AdminQuickSearchDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    if (identical(_activeQuickSearchToken, widget.instanceToken)) {
      _activeQuickSearchToken = null;
      _activeQuickSearchNavigator = null;
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final reports = ref.watch(reportsListProvider).value ?? const <Report>[];
    final aspirations =
        ref.watch(aspirationsListProvider(AspirationSort.terbaru)).value ??
        const <Aspiration>[];
    final query = _controller.text.trim().toLowerCase();
    final waitingCount = reports
        .where((r) => r.status == ReportStatus.menunggu)
        .length;

    final matchedReports = query.isEmpty
        ? reports.take(2).toList()
        : reports
              .where((r) {
                final hay = [
                  r.kode ?? '',
                  r.id,
                  r.kategori.label,
                  r.deskripsi,
                  r.alamat ?? '',
                  r.pelaporDisamarkan ?? '',
                ].join(' ').toLowerCase();
                return hay.contains(query);
              })
              .take(4)
              .toList();

    final matchedAspirations = query.isEmpty
        ? aspirations.take(1).toList()
        : aspirations
              .where((a) {
                final hay = [
                  a.judul,
                  a.isi,
                  a.tanggapan ?? '',
                  a.pembuatDisamarkan ?? '',
                ].join(' ').toLowerCase();
                return hay.contains(query);
              })
              .take(3)
              .toList();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: tokens.surfaceCard,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: tokens.glassBorder),
            boxShadow: [
              BoxShadow(
                color: tokens.cardShadow,
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari nomor laporan, lokasi, atau usulan',
                          prefixIcon: const Icon(Icons.search_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(color: tokens.glassBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(color: tokens.glassBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: tokens.accent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AdminGlassIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Tutup pencarian',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const AdminSectionLabel('Hasil cepat'),
                const SizedBox(height: 10),
                if (query.isEmpty) ...[
                  _QuickSearchTile(
                    icon: Icons.schedule_rounded,
                    title: 'Antrean menunggu verifikasi ($waitingCount)',
                    subtitle: 'Buka daftar laporan yang perlu ditindaklanjuti',
                    onTap: () {
                      Navigator.of(context).pop();
                      GoRouter.maybeOf(
                        widget.parentContext,
                      )?.go(Routes.adminLaporan);
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                for (final r in matchedReports) ...[
                  _QuickSearchTile(
                    icon: adminCategoryIcon(r.kategori),
                    title:
                        'Laporan ${r.kode ?? r.id} · ${r.kategori.label}',
                    subtitle:
                        '${r.alamat ?? r.deskripsi} · ${r.status.label}',
                    onTap: () => Navigator.of(context).pop(r),
                  ),
                  const SizedBox(height: 8),
                ],
                for (final a in matchedAspirations) ...[
                  _QuickSearchTile(
                    icon: Icons.favorite_outline_rounded,
                    title: 'Usulan · ${a.judul}',
                    subtitle:
                        '${a.jumlahDukungan} dukungan · ${a.status.label}',
                    onTap: () {
                      Navigator.of(context).pop();
                      GoRouter.maybeOf(
                        widget.parentContext,
                      )?.go(Routes.adminAspirasi);
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                if (query.isNotEmpty &&
                    matchedReports.isEmpty &&
                    matchedAspirations.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Tidak ada laporan atau usulan yang cocok dengan "$query".',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: tokens.textMuted),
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

class _QuickSearchTile extends StatelessWidget {
  const _QuickSearchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Material(
      color: tokens.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.glassBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tokens.accentContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: tokens.onAccentContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: tokens.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: tokens.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Padding bawah yang aman agar konten tidak tertutup dock kaca pada layar kompak.
double adminBottomPadding(BuildContext context) =>
    MediaQuery.sizeOf(context).width < kBreakpointMedium ? 108 : 32;
