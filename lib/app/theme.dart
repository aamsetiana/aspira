// ============================================================================
// ASPIRA — Tema dan token visual terpadu (Pearl Mauve Glass / Obsidian Plum)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §7.3, §13 & desain FigCraft (`desain/README.md`)
//
// ATURAN WAJIB: warna status TIDAK PERNAH menjadi satu-satunya pembeda.
// Selalu disertai label teks (lihat StatusBadge). Ini syarat aksesibilitas,
// bukan preferensi gaya.
// ============================================================================

import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../shared/models/enums.dart';

/// Warna utama aplikasi (Pearl Mauve / Obsidian Plum), seed Material 3.
const Color kSeedColor = Color(0xFF5B3A63);

/// Warna status dasar. Dipakai HANYA bersama label teks.
abstract final class StatusColors {
  static const Color menunggu = Color(0xFF6B7280); // abu-abu
  static const Color diverifikasi = Color(0xFF2563EB); // biru
  static const Color diproses = Color(0xFFEA580C); // oranye
  static const Color selesai = Color(0xFF16A34A); // hijau
  static const Color ditolak = Color(0xFFDC2626); // merah

  static Color forStatus(ReportStatus status) => switch (status) {
    ReportStatus.menunggu => menunggu,
    ReportStatus.diverifikasi => diverifikasi,
    ReportStatus.diproses => diproses,
    ReportStatus.selesai => selesai,
    ReportStatus.ditolak => ditolak,
  };
}

/// Warna status aspirasi dasar.
abstract final class AspirationStatusColors {
  static const Color ditinjau = Color(0xFF6B7280);
  static const Color diterima = Color(0xFF2563EB);
  static const Color diproses = Color(0xFFEA580C);
  static const Color selesai = Color(0xFF16A34A);
  static const Color belumDapatDilaksanakan = Color(0xFFDC2626);

  static Color forStatus(AspirationStatus status) => switch (status) {
    AspirationStatus.ditinjau => ditinjau,
    AspirationStatus.diterima => diterima,
    AspirationStatus.diproses => diproses,
    AspirationStatus.selesai => selesai,
    AspirationStatus.belumDapatDilaksanakan => belumDapatDilaksanakan,
  };
}

/// Pasangan warna pil status agar transisi Cerah ↔ Gelap terinterpolasi mulus.
@immutable
class StatusPillColors {
  const StatusPillColors({
    required this.fg,
    required this.bg,
    required this.border,
  });

  final Color fg;
  final Color bg;
  final Color border;

  static StatusPillColors lerp(
    StatusPillColors a,
    StatusPillColors b,
    double t,
  ) {
    return StatusPillColors(
      fg: Color.lerp(a.fg, b.fg, t)!,
      bg: Color.lerp(a.bg, b.bg, t)!,
      border: Color.lerp(a.border, b.border, t)!,
    );
  }
}

/// Token visual ASPIRA berbasis [ThemeExtension] sehingga Mode Cerah
/// (**Pearl Mauve Glass**) dan Mode Gelap (**Obsidian Plum Glass**) berbagi
/// identitas yang sama dan bertransisi mulus frame-by-frame via [lerp].
@immutable
class AspiraThemeTokens extends ThemeExtension<AspiraThemeTokens> {
  const AspiraThemeTokens({
    required this.darkBlend,
    required this.backgroundTop,
    required this.background,
    required this.backgroundBottom,
    required this.surfaceCard,
    required this.surfaceVariant,
    required this.glass,
    required this.glassStrong,
    required this.glassRose,
    required this.glassBorder,
    required this.cardShadow,
    required this.accent,
    required this.onAccent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.gold,
    required this.destructive,
    required this.textPrimary,
    required this.textMuted,
    required this.glowPlum,
    required this.glowWarm,
    required this.glowMist,
    required this.heroScrimTop,
    required this.heroScrimBottom,
    required this.dockBg,
    required this.dockBorder,
    required this.dockActiveBg,
    required this.dockActiveBorder,
    required this.dockActiveFg,
    required this.dockInactiveFg,
    required this.dockShadow,
    required this.sidebarBg,
    required this.sidebarActiveBg,
    required this.sidebarActiveFg,
    required this.sidebarInactiveFg,
    required this.statusMenunggu,
    required this.statusDiverifikasi,
    required this.statusDiproses,
    required this.statusSelesai,
    required this.statusDitolak,
  });

  final double darkBlend;

  // Permukaan & kaca
  final Color backgroundTop;
  final Color background;
  final Color backgroundBottom;
  final Color surfaceCard;
  final Color surfaceVariant;
  final Color glass;
  final Color glassStrong;
  final Color glassRose;
  final Color glassBorder;
  final Color cardShadow;

  // Merek & teks
  final Color accent;
  final Color onAccent;
  final Color accentContainer;
  final Color onAccentContainer;
  final Color gold;
  final Color destructive;
  final Color textPrimary;
  final Color textMuted;

  // Cahaya ambient & scrim hero
  final Color glowPlum;
  final Color glowWarm;
  final Color glowMist;
  final Color heroScrimTop;
  final Color heroScrimBottom;

  // Dock kaca mengapung & sidebar
  final Color dockBg;
  final Color dockBorder;
  final Color dockActiveBg;
  final Color dockActiveBorder;
  final Color dockActiveFg;
  final Color dockInactiveFg;
  final Color dockShadow;
  final Color sidebarBg;
  final Color sidebarActiveBg;
  final Color sidebarActiveFg;
  final Color sidebarInactiveFg;

  // Warna pil status terpadu (selaras FigCraft Cerah / Gelap)
  final StatusPillColors statusMenunggu;
  final StatusPillColors statusDiverifikasi;
  final StatusPillColors statusDiproses;
  final StatusPillColors statusSelesai;
  final StatusPillColors statusDitolak;

  bool get isDark => darkBlend >= 0.5;

  StatusPillColors statusForReport(ReportStatus status) => switch (status) {
    ReportStatus.menunggu => statusMenunggu,
    ReportStatus.diverifikasi => statusDiverifikasi,
    ReportStatus.diproses => statusDiproses,
    ReportStatus.selesai => statusSelesai,
    ReportStatus.ditolak => statusDitolak,
  };

  StatusPillColors statusForAspiration(AspirationStatus status) =>
      switch (status) {
        AspirationStatus.ditinjau => statusMenunggu,
        AspirationStatus.diterima => statusDiverifikasi,
        AspirationStatus.diproses => statusDiproses,
        AspirationStatus.selesai => statusSelesai,
        AspirationStatus.belumDapatDilaksanakan => statusDitolak,
      };

  static const AspiraThemeTokens light = AspiraThemeTokens(
    darkBlend: 0.0,
    backgroundTop: Color(0xFFE3CAE8),
    background: Color(0xFFF1E8F5),
    backgroundBottom: Color(0xFFF8F4FB),
    surfaceCard: Color(0xFFFAF7FC),
    surfaceVariant: Color(0xFFE8DDF0),
    glass: Color(0xA6FFFFFF),
    glassStrong: Color(0xCCFFFFFF),
    glassRose: Color(0x369C5E96),
    glassBorder: Color(0x385B3A63),
    cardShadow: Color(0x142A1633),
    accent: Color(0xFF5B3A63),
    onAccent: Color(0xFFFFFFFF),
    accentContainer: Color(0xFFE7D7EC),
    onAccentContainer: Color(0xFF321A38),
    gold: Color(0xFF9A6B12),
    destructive: Color(0xFFB42318),
    textPrimary: Color(0xFF1C1523),
    textMuted: Color(0xFF5E5169),
    glowPlum: Color(0x889C5FB0),
    glowWarm: Color(0x80E59482),
    glowMist: Color(0x528E76C8),
    heroScrimTop: Color(0x301A1120),
    heroScrimBottom: Color(0xCC1A1120),
    dockBg: Color(0xD6FAF6FC),
    dockBorder: Color(0x2E5B3A63),
    dockActiveBg: Color(0xFFE6D5EB),
    dockActiveBorder: Color(0x385B3A63),
    dockActiveFg: Color(0xFF2D1735),
    dockInactiveFg: Color(0xFF695974),
    dockShadow: Color(0x1C2A1633),
    sidebarBg: Color(0xEBFAF7FC),
    sidebarActiveBg: Color(0xFFEADCEB),
    sidebarActiveFg: Color(0xFF3E2247),
    sidebarInactiveFg: Color(0xFF5E5169),
    statusMenunggu: StatusPillColors(
      fg: Color(0xFF4E4759),
      bg: Color(0xFFECE9F0),
      border: Color(0x334E4759),
    ),
    statusDiverifikasi: StatusPillColors(
      fg: Color(0xFF0369A1),
      bg: Color(0xFFE0F2FE),
      border: Color(0x380369A1),
    ),
    statusDiproses: StatusPillColors(
      fg: Color(0xFFA94A06),
      bg: Color(0xFFFEF3DC),
      border: Color(0x38A94A06),
    ),
    statusSelesai: StatusPillColors(
      fg: Color(0xFF146C34),
      bg: Color(0xFFE2F5E9),
      border: Color(0x38146C34),
    ),
    statusDitolak: StatusPillColors(
      fg: Color(0xFFB42318),
      bg: Color(0xFFFDE8E8),
      border: Color(0x38B42318),
    ),
  );

  static const AspiraThemeTokens dark = AspiraThemeTokens(
    darkBlend: 1.0,
    backgroundTop: Color(0xFF1A1221),
    background: Color(0xFF0E0C13),
    backgroundBottom: Color(0xFF09080D),
    surfaceCard: Color(0xFF16141C),
    surfaceVariant: Color(0xFF1F1B27),
    glass: Color(0x1AFFFFFF),
    glassStrong: Color(0x28FFFFFF),
    glassRose: Color(0x33B07E9F),
    glassBorder: Color(0x24FFFFFF),
    cardShadow: Color(0x42000000),
    accent: Color(0xFFE4C7E3),
    onAccent: Color(0xFF1E1422),
    accentContainer: Color(0xFF3A2940),
    onAccentContainer: Color(0xFFF5E6F4),
    gold: Color(0xFFEBD98A),
    destructive: Color(0xFFFF9B94),
    textPrimary: Color(0xFFF6F3F8),
    textMuted: Color(0xB8E4DCE6),
    glowPlum: Color(0x9E7B4A7C),
    glowWarm: Color(0x857D4C42),
    glowMist: Color(0x474B316B),
    heroScrimTop: Color(0x380C0B10),
    heroScrimBottom: Color(0xDC0C0B10),
    dockBg: Color(0xCC1B1722),
    dockBorder: Color(0x2EFFFFFF),
    dockActiveBg: Color(0x24FFFFFF),
    dockActiveBorder: Color(0x28FFFFFF),
    dockActiveFg: Color(0xFFFFFFFF),
    dockInactiveFg: Color(0x99E4DCE6),
    dockShadow: Color(0x59000000),
    sidebarBg: Color(0xEB131119),
    sidebarActiveBg: Color(0x1FFFFFFF),
    sidebarActiveFg: Color(0xFFF6F3F8),
    sidebarInactiveFg: Color(0xFFA79EB0),
    statusMenunggu: StatusPillColors(
      fg: Color(0xFFD0CBD6),
      bg: Color(0x24FFFFFF),
      border: Color(0x38D0CBD6),
    ),
    statusDiverifikasi: StatusPillColors(
      fg: Color(0xFF8CD4FF),
      bg: Color(0xFF13344A),
      border: Color(0x4D8CD4FF),
    ),
    statusDiproses: StatusPillColors(
      fg: Color(0xFFF7CA79),
      bg: Color(0xFF3D2B14),
      border: Color(0x4DF7CA79),
    ),
    statusSelesai: StatusPillColors(
      fg: Color(0xFF8CE5AE),
      bg: Color(0xFF143524),
      border: Color(0x4D8CE5AE),
    ),
    statusDitolak: StatusPillColors(
      fg: Color(0xFFFFA39E),
      bg: Color(0xFF421B22),
      border: Color(0x4DFFA39E),
    ),
  );

  static AspiraThemeTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AspiraThemeTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AspiraThemeTokens copyWith({
    double? darkBlend,
    Color? backgroundTop,
    Color? background,
    Color? backgroundBottom,
    Color? surfaceCard,
    Color? surfaceVariant,
    Color? glass,
    Color? glassStrong,
    Color? glassRose,
    Color? glassBorder,
    Color? cardShadow,
    Color? accent,
    Color? onAccent,
    Color? accentContainer,
    Color? onAccentContainer,
    Color? gold,
    Color? destructive,
    Color? textPrimary,
    Color? textMuted,
    Color? glowPlum,
    Color? glowWarm,
    Color? glowMist,
    Color? heroScrimTop,
    Color? heroScrimBottom,
    Color? dockBg,
    Color? dockBorder,
    Color? dockActiveBg,
    Color? dockActiveBorder,
    Color? dockActiveFg,
    Color? dockInactiveFg,
    Color? dockShadow,
    Color? sidebarBg,
    Color? sidebarActiveBg,
    Color? sidebarActiveFg,
    Color? sidebarInactiveFg,
    StatusPillColors? statusMenunggu,
    StatusPillColors? statusDiverifikasi,
    StatusPillColors? statusDiproses,
    StatusPillColors? statusSelesai,
    StatusPillColors? statusDitolak,
  }) {
    return AspiraThemeTokens(
      darkBlend: darkBlend ?? this.darkBlend,
      backgroundTop: backgroundTop ?? this.backgroundTop,
      background: background ?? this.background,
      backgroundBottom: backgroundBottom ?? this.backgroundBottom,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      glass: glass ?? this.glass,
      glassStrong: glassStrong ?? this.glassStrong,
      glassRose: glassRose ?? this.glassRose,
      glassBorder: glassBorder ?? this.glassBorder,
      cardShadow: cardShadow ?? this.cardShadow,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentContainer: accentContainer ?? this.accentContainer,
      onAccentContainer: onAccentContainer ?? this.onAccentContainer,
      gold: gold ?? this.gold,
      destructive: destructive ?? this.destructive,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      glowPlum: glowPlum ?? this.glowPlum,
      glowWarm: glowWarm ?? this.glowWarm,
      glowMist: glowMist ?? this.glowMist,
      heroScrimTop: heroScrimTop ?? this.heroScrimTop,
      heroScrimBottom: heroScrimBottom ?? this.heroScrimBottom,
      dockBg: dockBg ?? this.dockBg,
      dockBorder: dockBorder ?? this.dockBorder,
      dockActiveBg: dockActiveBg ?? this.dockActiveBg,
      dockActiveBorder: dockActiveBorder ?? this.dockActiveBorder,
      dockActiveFg: dockActiveFg ?? this.dockActiveFg,
      dockInactiveFg: dockInactiveFg ?? this.dockInactiveFg,
      dockShadow: dockShadow ?? this.dockShadow,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      sidebarActiveBg: sidebarActiveBg ?? this.sidebarActiveBg,
      sidebarActiveFg: sidebarActiveFg ?? this.sidebarActiveFg,
      sidebarInactiveFg: sidebarInactiveFg ?? this.sidebarInactiveFg,
      statusMenunggu: statusMenunggu ?? this.statusMenunggu,
      statusDiverifikasi: statusDiverifikasi ?? this.statusDiverifikasi,
      statusDiproses: statusDiproses ?? this.statusDiproses,
      statusSelesai: statusSelesai ?? this.statusSelesai,
      statusDitolak: statusDitolak ?? this.statusDitolak,
    );
  }

  @override
  AspiraThemeTokens lerp(covariant ThemeExtension<AspiraThemeTokens>? other, double t) {
    if (other is! AspiraThemeTokens) return this;
    return AspiraThemeTokens(
      darkBlend: lerpDouble(darkBlend, other.darkBlend, t)!,
      backgroundTop: Color.lerp(backgroundTop, other.backgroundTop, t)!,
      background: Color.lerp(background, other.background, t)!,
      backgroundBottom:
          Color.lerp(backgroundBottom, other.backgroundBottom, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      glassStrong: Color.lerp(glassStrong, other.glassStrong, t)!,
      glassRose: Color.lerp(glassRose, other.glassRose, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentContainer: Color.lerp(accentContainer, other.accentContainer, t)!,
      onAccentContainer: Color.lerp(onAccentContainer, other.onAccentContainer, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      glowPlum: Color.lerp(glowPlum, other.glowPlum, t)!,
      glowWarm: Color.lerp(glowWarm, other.glowWarm, t)!,
      glowMist: Color.lerp(glowMist, other.glowMist, t)!,
      heroScrimTop: Color.lerp(heroScrimTop, other.heroScrimTop, t)!,
      heroScrimBottom: Color.lerp(heroScrimBottom, other.heroScrimBottom, t)!,
      dockBg: Color.lerp(dockBg, other.dockBg, t)!,
      dockBorder: Color.lerp(dockBorder, other.dockBorder, t)!,
      dockActiveBg: Color.lerp(dockActiveBg, other.dockActiveBg, t)!,
      dockActiveBorder: Color.lerp(dockActiveBorder, other.dockActiveBorder, t)!,
      dockActiveFg: Color.lerp(dockActiveFg, other.dockActiveFg, t)!,
      dockInactiveFg: Color.lerp(dockInactiveFg, other.dockInactiveFg, t)!,
      dockShadow: Color.lerp(dockShadow, other.dockShadow, t)!,
      sidebarBg: Color.lerp(sidebarBg, other.sidebarBg, t)!,
      sidebarActiveBg: Color.lerp(sidebarActiveBg, other.sidebarActiveBg, t)!,
      sidebarActiveFg: Color.lerp(sidebarActiveFg, other.sidebarActiveFg, t)!,
      sidebarInactiveFg: Color.lerp(sidebarInactiveFg, other.sidebarInactiveFg, t)!,
      statusMenunggu: StatusPillColors.lerp(statusMenunggu, other.statusMenunggu, t),
      statusDiverifikasi:
          StatusPillColors.lerp(statusDiverifikasi, other.statusDiverifikasi, t),
      statusDiproses: StatusPillColors.lerp(statusDiproses, other.statusDiproses, t),
      statusSelesai: StatusPillColors.lerp(statusSelesai, other.statusSelesai, t),
      statusDitolak: StatusPillColors.lerp(statusDitolak, other.statusDitolak, t),
    );
  }
}

ThemeData _buildTheme(Brightness brightness) {
  final tokens =
      brightness == Brightness.dark ? AspiraThemeTokens.dark : AspiraThemeTokens.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: kSeedColor,
    brightness: brightness,
  ).copyWith(
    primary: tokens.accent,
    onPrimary: tokens.onAccent,
    primaryContainer: tokens.accentContainer,
    onPrimaryContainer: tokens.onAccentContainer,
    surface: tokens.surfaceCard,
    onSurface: tokens.textPrimary,
    onSurfaceVariant: tokens.textMuted,
    outlineVariant: tokens.glassBorder,
    error: tokens.destructive,
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: tokens.background,
    useMaterial3: true,
    extensions: [tokens],
    // Area sentuh minimal 48 dp (RANCANGAN §13)
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: tokens.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: tokens.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: tokens.glass,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: tokens.glassBorder),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.surfaceCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: tokens.glassBorder),
      ),
      titleTextStyle: TextStyle(
        color: tokens.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: TextStyle(
        color: tokens.textMuted,
        fontSize: 14,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: tokens.glassBorder,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tokens.accent,
        foregroundColor: tokens.onAccent,
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.textPrimary,
        side: BorderSide(color: tokens.glassBorder),
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: tokens.accent,
        minimumSize: const Size(48, 48),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.glassStrong,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.glassBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.accent, width: 1.5),
      ),
      labelStyle: TextStyle(color: tokens.textMuted),
      hintStyle: TextStyle(color: tokens.textMuted),
      prefixIconColor: tokens.textMuted,
      suffixIconColor: tokens.textMuted,
      // Tidak ada teks lebih kecil dari 12 sp (RANCANGAN §13)
      helperStyle: const TextStyle(fontSize: 13),
      errorStyle: const TextStyle(fontSize: 13),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: tokens.dockBg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: tokens.dockActiveBg,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? tokens.dockActiveFg : tokens.dockInactiveFg,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? tokens.dockActiveFg : tokens.dockInactiveFg,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: tokens.sidebarBg,
      indicatorColor: tokens.sidebarActiveBg,
      selectedIconTheme: IconThemeData(color: tokens.sidebarActiveFg),
      unselectedIconTheme: IconThemeData(color: tokens.sidebarInactiveFg),
      selectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: tokens.sidebarActiveFg,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: tokens.sidebarInactiveFg,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: tokens.surfaceCard,
      contentTextStyle: TextStyle(color: tokens.textPrimary, fontSize: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.glassBorder),
      ),
    ),
  );
}

ThemeData buildLightTheme() => _buildTheme(Brightness.light);

ThemeData buildDarkTheme() => _buildTheme(Brightness.dark);
