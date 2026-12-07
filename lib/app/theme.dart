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

/// Warna utama aplikasi (biru tua), dipakai sebagai seed Material 3.
const Color kSeedColor = Color(0xFF1A3A6B);

/// Warna status. Dipakai HANYA bersama label teks.
abstract final class StatusColors {
  static const Color menunggu = Color(0xFF6B7280);      // abu-abu
  static const Color diverifikasi = Color(0xFF2563EB);  // biru
  static const Color diproses = Color(0xFFEA580C);      // oranye
  static const Color selesai = Color(0xFF16A34A);       // hijau
  static const Color ditolak = Color(0xFFDC2626);       // merah
}

/// Warna status aspirasi.
abstract final class AspirationStatusColors {
  static const Color ditinjau = Color(0xFF6B7280);
  static const Color diterima = Color(0xFF16A34A);
  static const Color belumDapatDilaksanakan = Color(0xFFDC2626);
}

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kSeedColor,
    brightness: Brightness.light,
  );

  return ThemeData(
    colorScheme: scheme,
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
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      // Tidak ada teks lebih kecil dari 12 sp (RANCANGAN §13)
      helperStyle: TextStyle(fontSize: 13),
      errorStyle: TextStyle(fontSize: 13),
    ),
  );
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kSeedColor,
    brightness: Brightness.dark,
  );
  return ThemeData(colorScheme: scheme, useMaterial3: true);
}
