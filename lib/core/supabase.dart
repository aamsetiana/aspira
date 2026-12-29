// ============================================================================
// ASPIRA — Inisialisasi Supabase
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §8.3, §10.2
//
// KEAMANAN: yang boleh ada di klien hanya ANON KEY. Anon key memang dirancang
// publik; yang melindungi data adalah Row Level Security (migrasi 0002).
// SERVICE ROLE KEY tidak boleh pernah muncul di aplikasi.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'secure_session_storage.dart';

/// URL proyek Supabase. Isi lewat:
///   flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// Jangan menaruh nilai asli di kode sumber yang di-commit.
const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
// Sejak supabase_flutter 2.18, 'anon key' berganti nama menjadi
// 'publishable key'. Nilainya sama: kunci publik yang dilindungi RLS.
const String _supabasePublishableKey =
    String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

/// URL callback OAuth native (iOS, macOS, Android, desktop).
/// Pada Web, redirect otomatis kembali ke origin browser saat ini.
const String kOAuthRedirectUrl = String.fromEnvironment(
  'ASPIRA_OAUTH_REDIRECT_URL',
  defaultValue: 'id.ac.aspira.aspira://login-callback',
);

/// Aktifkan mode demo lokal tanpa proyek Supabase live:
///   flutter run --dart-define=ASPIRA_DEMO_MODE=true
const bool kDemoMode = bool.fromEnvironment('ASPIRA_DEMO_MODE');

/// True bila kredensial Supabase sudah dikirim lewat `--dart-define`.
bool get isSupabaseConfigured =>
    _supabaseUrl.isNotEmpty && _supabasePublishableKey.isNotEmpty;

/// Klien Supabase global. Hanya boleh diakses dari lapisan repository
/// (RANCANGAN §8.2) — widget tidak boleh memakainya langsung.
SupabaseClient get supabase => Supabase.instance.client;

Future<void> initSupabase() async {
  if (_supabaseUrl.isEmpty || _supabasePublishableKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY belum diisi.\n'
      'Jalankan dengan:\n'
      '  flutter run \\\n'
      '    --dart-define=SUPABASE_URL=https://<proyek>.supabase.co \\\n'
      '    --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>\n'
      'Lihat README.md bagian "Menjalankan".',
    );
  }

  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabasePublishableKey,
    authOptions: FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
      localStorage: kIsWeb ? null : const SecureSessionStorage(),
    ),
  );
}
