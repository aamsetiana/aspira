// ============================================================================
// ASPIRA — Titik masuk aplikasi
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §8.2 (lapisan), Lampiran B (struktur folder)
//
// Urutan inisialisasi penting: Supabase harus siap sebelum router dibangun,
// karena router membaca status sesi untuk redirect peran.
// ============================================================================

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/supabase.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Gagal cepat dan jelas bila konfigurasi belum diisi, daripada error
  // membingungkan di tengah alur login.
  await initSupabase();

  runApp(const ProviderScope(child: AspiraApp()));
}
