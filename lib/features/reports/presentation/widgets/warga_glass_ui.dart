// ============================================================================
// ASPIRA — Utilitas Visual Warga (Obsidian Plum Glass / Pearl Mauve Glass)
// ----------------------------------------------------------------------------
// Selaras dengan desain FigCraft `03 · Layar Warga` (Gelap & Cerah).
// Dipakai khusus oleh layar milik @BadotBae (Issues #6, #7, #8).
// Tidak mengimpor supabase_flutter dan menjaga area sentuh >= 48 dp.
// ============================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/supabase.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';

/// Palet token Obsidian Plum Glass (Gelap) & Pearl Mauve Glass (Cerah).
class WargaPalette {
  const WargaPalette._({
    required this.isDark,
    required this.background,
    required this.surfaceCard,
    required this.glass,
    required this.glassStrong,
    required this.glassRose,
    required this.glassBorder,
    required this.accent,
    required this.onAccent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.gold,
    required this.textPrimary,
    required this.textMuted,
    required this.glowPlum,
    required this.glowWarm,
    required this.heroScrimTop,
    required this.heroScrimBottom,
  });

  final bool isDark;
  final Color background;
  final Color surfaceCard;
  final Color glass;
  final Color glassStrong;
  final Color glassRose;
  final Color glassBorder;
  final Color accent;
  final Color onAccent;
  final Color accentContainer;
  final Color onAccentContainer;
  final Color gold;
  final Color textPrimary;
  final Color textMuted;
  final Color glowPlum;
  final Color glowWarm;
  final Color heroScrimTop;
  final Color heroScrimBottom;

  static WargaPalette of(BuildContext context) {
    final t = AspiraThemeTokens.of(context);
    return WargaPalette._(
      isDark: t.isDark,
      background: t.background,
      surfaceCard: t.surfaceCard,
      glass: t.glass,
      glassStrong: t.glassStrong,
      glassRose: t.glassRose,
      glassBorder: t.glassBorder,
      accent: t.accent,
      onAccent: t.onAccent,
      accentContainer: t.accentContainer,
      onAccentContainer: t.onAccentContainer,
      gold: t.gold,
      textPrimary: t.textPrimary,
      textMuted: t.textMuted,
      glowPlum: t.glowPlum,
      glowWarm: t.glowWarm,
      heroScrimTop: t.heroScrimTop,
      heroScrimBottom: t.heroScrimBottom,
    );
  }
}

/// Latar ambient bercahaya lembut — didelegasikan ke [AspiraAmbientBackdrop]
/// agar Mode Cerah dan Gelap memakai pohon widget yang sama (crossfade mulus).
class WargaAmbientBackdrop extends StatelessWidget {
  const WargaAmbientBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => AspiraAmbientBackdrop(child: child);
}

/// Kartu kaca dengan rim tipis 1 px — didelegasikan ke [AspiraGlassCard].
class WargaGlassCard extends StatelessWidget {
  const WargaGlassCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.roseTint = false,
    this.strong = false,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool roseTint;
  final bool strong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AspiraGlassCard(
      padding: padding,
      borderRadius: borderRadius,
      roseTint: roseTint,
      strong: strong,
      onTap: onTap,
      child: child,
    );
  }
}

/// Tombol ikon kaca bundar minimal 48×48 dp (sesuai RANCANGAN §13).
class WargaGlassIconButton extends StatelessWidget {
  const WargaGlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount = 0,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.glass,
        shape: CircleBorder(side: BorderSide(color: p.glassBorder)),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 22, color: p.textPrimary),
                if (badgeCount > 0)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: p.gold,
                        shape: BoxShape.circle,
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

/// Avatar warga: mendukung pratinjau bytes lokal, data URI base64, URL foto
/// publik (`CachedNetworkImage`), serta cadangan inisial (maksimal 2 huruf).
class WargaInitialsAvatar extends StatelessWidget {
  const WargaInitialsAvatar({
    required this.name,
    this.size = 44,
    this.avatarUrl,
    this.avatarBytes,
    super.key,
  });

  final String name;
  final double size;
  final String? avatarUrl;
  final Uint8List? avatarBytes;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'W';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Uint8List? _decodeDataUri(String url) {
    final commaIdx = url.indexOf(',');
    if (commaIdx < 0) return null;
    try {
      return base64Decode(url.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final initialsView = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.accentContainer,
        shape: BoxShape.circle,
        border: Border.all(color: p.accent.withValues(alpha: 0.45)),
      ),
      child: Text(
        _initials,
        style: TextStyle(
          color: p.onAccentContainer,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    Widget? photo;
    final directBytes = avatarBytes;
    final url = avatarUrl?.trim();
    if (directBytes != null && directBytes.isNotEmpty) {
      photo = Image.memory(
        directBytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => initialsView,
      );
    } else if (url != null && url.startsWith('data:image/')) {
      final decoded = _decodeDataUri(url);
      if (decoded != null && decoded.isNotEmpty) {
        photo = Image.memory(
          decoded,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => initialsView,
        );
      }
    } else if (url != null &&
        (url.startsWith('http://') || url.startsWith('https://'))) {
      photo = CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, _) => initialsView,
        errorWidget: (_, _, _) => initialsView,
      );
    }

    if (photo == null) return initialsView;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: p.accent.withValues(alpha: 0.45)),
      ),
      child: ClipOval(child: photo),
    );
  }
}

/// Ikon, aset foto contoh, dan gradien ilustrasi kartu untuk setiap kategori.
IconData categoryIcon(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => Icons.route_rounded,
  ReportCategory.lampuMati => Icons.lightbulb_outline_rounded,
  ReportCategory.sampah => Icons.delete_outline_rounded,
  ReportCategory.drainase => Icons.water_drop_outlined,
  ReportCategory.fasilitasUmum => Icons.domain_rounded,
  ReportCategory.lainnya => Icons.category_outlined,
};

String categoryPhotoAsset(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => 'assets/images/foto-jalan-rusak.jpg',
  ReportCategory.lampuMati => 'assets/images/foto-lampu-jalan.jpg',
  ReportCategory.sampah => 'assets/images/foto-sampah.jpg',
  ReportCategory.drainase => 'assets/images/foto-drainase.jpg',
  ReportCategory.fasilitasUmum => 'assets/images/foto-kota.jpg',
  ReportCategory.lainnya => 'assets/images/foto-kota.jpg',
};

/// Menampilkan foto laporan dari URL publik (Supabase Storage) bila tersedia
/// via [CachedNetworkImage], dengan cadangan aset kategori lokal untuk mode
/// demo atau saat gagal memuat.
class ReportPhotoImage extends StatelessWidget {
  const ReportPhotoImage({
    required this.report,
    this.photo,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    super.key,
  });

  final Report report;
  final ReportPhoto? photo;
  final double? width;
  final double? height;
  final BoxFit fit;

  String? _resolveNetworkUrl() {
    final direct = photo?.publicUrl?.trim();
    if (direct != null &&
        (direct.startsWith('http://') || direct.startsWith('https://'))) {
      return direct;
    }
    if (photo != null) return null;
    for (final item in report.fotos) {
      final url = item.publicUrl?.trim();
      if (item.jenis == PhotoKind.bukti &&
          url != null &&
          (url.startsWith('http://') || url.startsWith('https://'))) {
        return url;
      }
    }
    for (final item in report.fotos) {
      final url = item.publicUrl?.trim();
      if (url != null &&
          (url.startsWith('http://') || url.startsWith('https://'))) {
        return url;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isLive = isSupabaseConfigured && !kDemoMode;
    final tokens = AspiraThemeTokens.of(context);
    final Widget fallback = isLive
        ? Container(
            width: width,
            height: height,
            color: tokens.glass,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  categoryIcon(report.kategori),
                  size: 28,
                  color: tokens.textMuted,
                ),
                const SizedBox(height: 6),
                Text(
                  'Foto belum tersedia',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: tokens.textMuted,
                  ),
                ),
              ],
            ),
          )
        : Image.asset(
            categoryPhotoAsset(report.kategori),
            width: width,
            height: height,
            fit: fit,
          );
    final url = _resolveNetworkUrl();
    if (url == null) return fallback;
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
}

List<Color> categoryGradient(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => const [Color(0xFF4F384A), Color(0xFF211722)],
  ReportCategory.lampuMati => const [Color(0xFF273452), Color(0xFF14111D)],
  ReportCategory.sampah => const [Color(0xFF2D463E), Color(0xFF151E1C)],
  ReportCategory.drainase => const [Color(0xFF254154), Color(0xFF111B24)],
  ReportCategory.fasilitasUmum => const [Color(0xFF4A3D32), Color(0xFF1D1714)],
  ReportCategory.lainnya => const [Color(0xFF40344F), Color(0xFF191421)],
};

/// Format waktu ringkas Bahasa Indonesia tanpa ketergantungan locale intl.
String formatRelativeId(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.isNegative || diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return '${dt.day.toString().padLeft(2, '0')}/'
      '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}

String formatShortDateTimeId(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final m = months[dt.month - 1];
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} $m ${dt.year} · $hh:$mm';
}

/// Dialog informasi layanan darurat 112 (dipakai Beranda & Profil).
Future<void> showEmergencyHelpDialog(BuildContext context) {
  final p = WargaPalette.of(context);
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: p.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: p.glassBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bantuan & layanan darurat',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.gold.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: p.gold,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Bukan untuk darurat · Hubungi 112 jika mendesak',
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'ASPIRA melayani laporan fasilitas umum non-darurat. Untuk '
              'kebakaran, medis, atau keamanan, langsung hubungi 112.',
              style: TextStyle(
                color: p.textMuted,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Membuka layar penuh Notifikasi (dipakai Beranda & Profil).
void openNotificationsPage(BuildContext context, List<Report> myReports) {
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => _NotifikasiPage(reports: myReports),
    ),
  );
}

class _NotifikasiPage extends StatelessWidget {
  const _NotifikasiPage({required this.reports});

  final List<Report> reports;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final now = DateTime.now();
    final todayItems = <Report>[];
    final weekItems = <Report>[];

    for (final r in reports) {
      if (now.difference(r.diperbaruiPada).inHours < 24) {
        todayItems.add(r);
      } else {
        weekItems.add(r);
      }
    }

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Row(
                children: [
                  WargaGlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifikasi',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Pembaruan laporan & usulan',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (reports.isEmpty)
                const EmptyStateView(
                  title: 'Belum ada notifikasi',
                  message: 'Pembaruan status laporan Anda akan muncul di sini.',
                )
              else ...[
                if (todayItems.isNotEmpty) ...[
                  _NotifSectionLabel(label: 'HARI INI', p: p),
                  const SizedBox(height: 10),
                  for (final r in todayItems)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _NotifCard(report: r, roseTint: true),
                    ),
                  const SizedBox(height: 10),
                ],
                if (weekItems.isNotEmpty) ...[
                  _NotifSectionLabel(label: 'MINGGU INI', p: p),
                  const SizedBox(height: 10),
                  for (final r in weekItems)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _NotifCard(
                        report: r,
                        roseTint: r.status != ReportStatus.selesai,
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NotifSectionLabel extends StatelessWidget {
  const _NotifSectionLabel({required this.label, required this.p});

  final String label;
  final WargaPalette p;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: p.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      ),
    );
  }
}

class _NotifCard extends StatelessWidget {
  const _NotifCard({required this.report, required this.roseTint});

  final Report report;
  final bool roseTint;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final lastNote = report.riwayatStatus.isNotEmpty
        ? (report.riwayatStatus.last.catatan ?? report.deskripsi)
        : report.deskripsi;

    return WargaGlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 24,
      roseTint: roseTint,
      onTap: () {
        Navigator.of(context).pop();
        context.go(Routes.detailLaporan(report.id));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: StatusBadge(status: report.status)),
              const SizedBox(width: 8),
              Text(
                formatRelativeId(report.diperbaruiPada),
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Laporan ${report.kode ?? report.id} ${report.status.label.toLowerCase()}',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            lastNote,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
