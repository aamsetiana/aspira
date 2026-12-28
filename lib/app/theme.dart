// ============================================================================
// ASPIRA — Tema dan warna status
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §7.3, §13
//
// ATURAN WAJIB: warna status TIDAK PERNAH menjadi satu-satunya pembeda.
// Selalu disertai label teks (lihat StatusBadge). Ini syarat aksesibilitas,
// bukan preferensi gaya.
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../shared/models/enums.dart';

/// Warna utama aplikasi (Pearl Plum / Obsidian Plum), seed Material 3
/// selaras dengan desain FigCraft (`desain/README.md`).
const Color kSeedColor = Color(0xFF5B3A63);

/// Warna status. Dipakai HANYA bersama label teks.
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

/// Warna status aspirasi.
abstract final class AspirationStatusColors {
  static const Color ditinjau = Color(0xFF6B7280);
  static const Color diterima = Color(0xFF16A34A);
  static const Color belumDapatDilaksanakan = Color(0xFFDC2626);

  static Color forStatus(AspirationStatus status) => switch (status) {
    AspirationStatus.ditinjau => ditinjau,
    AspirationStatus.diterima => diterima,
    AspirationStatus.belumDapatDilaksanakan => belumDapatDilaksanakan,
  };
}

ThemeData _buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: kSeedColor,
    brightness: brightness,
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: brightness == Brightness.dark
        ? const Color(0xFF0C0B10)
        : const Color(0xFFF4EFF6),
    useMaterial3: true,
    // Area sentuh minimal 48 dp (RANCANGAN §13)
    visualDensity: VisualDensity.standard,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      // Tidak ada teks lebih kecil dari 12 sp (RANCANGAN §13)
      helperStyle: TextStyle(fontSize: 13),
      errorStyle: TextStyle(fontSize: 13),
    ),
  );
}

ThemeData buildLightTheme() => _buildTheme(Brightness.light);

ThemeData buildDarkTheme() => _buildTheme(Brightness.dark);
