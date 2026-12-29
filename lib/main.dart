// ============================================================================
// ASPIRA — Titik masuk aplikasi
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §8.2 (lapisan), Lampiran B (struktur folder)
//
// Urutan inisialisasi penting: Supabase harus siap sebelum router dibangun,
// karena router membaca status sesi untuk redirect peran.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/theme.dart';
import 'core/supabase.dart';
import 'shared/widgets/aspira_surface.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mode demo lokal hanya aktif bila diminta eksplisit lewat:
  //   flutter run --dart-define=ASPIRA_DEMO_MODE=true
  if (kDemoMode) {
    runApp(const ProviderScope(child: AspiraApp()));
    return;
  }

  // Tanpa kredensial Supabase, tampilkan panduan konfigurasi — jangan jatuh
  // diam-diam ke data dummy pada mode produksi/live.
  if (!isSupabaseConfigured) {
    runApp(const _SupabaseConfigRequiredApp());
    return;
  }

  await initSupabase();
  runApp(const ProviderScope(child: AspiraApp()));
}

class _SupabaseConfigRequiredApp extends StatelessWidget {
  const _SupabaseConfigRequiredApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ASPIRA — Konfigurasi Supabase',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      home: const _SupabaseConfigRequiredScreen(),
    );
  }
}

class _SupabaseConfigRequiredScreen extends StatelessWidget {
  const _SupabaseConfigRequiredScreen();

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AspiraGlassCard(
                  padding: const EdgeInsets.all(24),
                  borderRadius: 28,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: tokens.accentContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.cloud_off_rounded,
                            color: tokens.onAccentContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Konfigurasi Supabase Diperlukan',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Aplikasi berjalan tanpa data dummy. Sambungkan proyek Supabase live sebelum masuk sebagai Warga atau Admin.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _StepItem(
                        number: '1',
                        text:
                            'Salin dart_define.example.json menjadi dart_define.json lalu isi SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY.',
                        tokens: tokens,
                      ),
                      const SizedBox(height: 10),
                      _StepItem(
                        number: '2',
                        text:
                            'Jalankan migrasi 0001 sampai 0004 secara berurutan di SQL Editor Supabase.',
                        tokens: tokens,
                      ),
                      const SizedBox(height: 10),
                      _StepItem(
                        number: '3',
                        text:
                            'Promosikan akun admin pertama lewat supabase/scripts/setup_admin.sql.',
                        tokens: tokens,
                      ),
                      const SizedBox(height: 10),
                      _StepItem(
                        number: '4',
                        text:
                            'Jalankan ulang aplikasi dengan:\nflutter run --dart-define-from-file=dart_define.json',
                        tokens: tokens,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Lihat panduan lengkap di SETUP_SUPABASE.md.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({
    required this.number,
    required this.text,
    required this.tokens,
  });

  final String number;
  final String text;
  final AspiraThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.accentContainer,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tokens.onAccentContainer,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: tokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
