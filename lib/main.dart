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

  // Mode demo lokal (--dart-define=ASPIRA_DEMO_MODE=true) memakai repository
  // in-memory sehingga tim bisa membangun UI tanpa proyek Supabase live.
  if (!kDemoMode) {
    await initSupabase();
  }

  runApp(const ProviderScope(child: AspiraApp()));
}
