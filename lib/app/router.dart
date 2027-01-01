// ============================================================================
// ASPIRA — Router dan penjagaan peran
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §8.4, §10.1
//
// PENTING: redirect di sini adalah lapisan PERTAMA (kenyamanan UI).
// Lapisan yang MENENTUKAN adalah Row Level Security di database. Jangan
// pernah menganggap penjagaan di router sebagai keamanan — pengguna bisa
// memanggil API Supabase langsung tanpa melewati router ini.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/dasbor_admin_page.dart';
import '../features/admin/presentation/kelola_aspirasi_page.dart';
import '../features/admin/presentation/kelola_laporan_page.dart';
import '../features/admin/presentation/pengaturan_admin_page.dart';
import '../features/aspirations/presentation/aspirasi_page.dart';
import '../features/auth/presentation/atur_ulang_sandi_page.dart';
import '../features/auth/presentation/daftar_page.dart';
import '../features/auth/presentation/masuk_page.dart';
import '../features/auth/presentation/pembuka_page.dart';
import '../features/auth/presentation/profil_page.dart';
import '../features/reports/presentation/beranda_page.dart';
import '../features/reports/presentation/detail_laporan_page.dart';
import '../features/reports/presentation/lapor_page.dart';
import '../features/reports/presentation/laporan_saya_page.dart';
import '../features/reports/presentation/peta_page.dart';
import '../shared/widgets/app_shell.dart';

/// Rute aplikasi. Dikumpulkan di satu tempat agar mudah diaudit.
abstract final class Routes {
  static const pembuka = '/pembuka';
  static const masuk = '/masuk';
  static const daftar = '/daftar';
  static const aturUlangSandi = '/atur-ulang-sandi';
  static const loginCallback = '/login-callback';
  static const beranda = '/beranda';
  static const peta = '/peta';
  static const lapor = '/lapor';
  static const laporanSaya = '/laporan-saya';
  static const aspirasi = '/aspirasi';
  static const profil = '/profil';
  static const admin = '/admin';
  static const adminLaporan = '/admin/laporan';
  static const adminAspirasi = '/admin/aspirasi';
  static const adminPengaturan = '/admin/pengaturan';

  static String detailLaporan(String id) => '/laporan/$id';
}

/// Status sesi ringkas yang dibutuhkan router.
///
/// Sengaja tidak bergantung pada tipe Supabase agar router mudah diuji
/// dengan data palsu.
class AuthState {
  const AuthState({
    this.userId,
    this.isAdmin = false,
    this.loading = true,
    this.passwordRecovery = false,
  });

  final String? userId;
  final bool isAdmin;
  final bool loading;
  final bool passwordRecovery;

  bool get isSignedIn => userId != null;
}

/// Membangun router. [authState] dibaca ulang setiap kali sesi berubah.
GoRouter buildRouter(
  ValueListenable<AuthState> authState, {
  String initialLocation = Routes.beranda,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: authState,
    redirect: (context, state) {
      final auth = authState.value;
      final loc = state.matchedLocation;
      final isAuthRoute = loc == Routes.masuk || loc == Routes.daftar;
      final isRootOrCallback = loc == '/' ||
          loc.isEmpty ||
          loc == Routes.loginCallback ||
          state.uri.path == '/';

      // Selama sesi masih dimuat, tampilkan layar Pembuka agar tidak berkedip
      // ke halaman masuk bagi pengguna yang sebenarnya sudah login.
      if (auth.loading) {
        return loc == Routes.pembuka ? null : Routes.pembuka;
      }

      if (auth.passwordRecovery) {
        return loc == Routes.aturUlangSandi ? null : Routes.aturUlangSandi;
      }
      if (loc == Routes.aturUlangSandi) {
        return auth.isSignedIn
            ? (auth.isAdmin ? Routes.admin : Routes.beranda)
            : Routes.masuk;
      }

      if (!auth.isSignedIn) {
        // Pada custom scheme `id.ac.aspira.aspira://login-callback?code=...`,
        // `login-callback` adalah host sehingga path URI-nya adalah `/`.
        final hasOAuthPayload = isRootOrCallback &&
            (state.uri.queryParameters.containsKey('code') ||
                state.uri.fragment.contains('access_token'));
        if (hasOAuthPayload) return null;
        return isAuthRoute ? null : Routes.masuk;
      }

      // Sudah masuk tetapi membuka halaman masuk/daftar/pembuka/akar/callback → arahkan sesuai peran.
      if (isAuthRoute || loc == Routes.pembuka || isRootOrCallback) {
        return auth.isAdmin ? Routes.admin : Routes.beranda;
      }

      // Warga yang membuka /admin/* → tolak di lapisan UI.
      // (Database tetap menolak lewat RLS walaupun ini dilewati.)
      if (loc.startsWith('/admin') && !auth.isAdmin) return Routes.beranda;

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const PembukaPage(),
      ),
      GoRoute(
        path: Routes.pembuka,
        builder: (context, state) => const PembukaPage(),
      ),
      GoRoute(
        path: Routes.masuk,
        builder: (context, state) => const MasukPage(),
      ),
      GoRoute(
        path: Routes.daftar,
        builder: (context, state) => const DaftarPage(),
      ),
      GoRoute(
        path: Routes.aturUlangSandi,
        builder: (context, state) => const AturUlangSandiPage(),
      ),
      GoRoute(
        path: Routes.loginCallback,
        builder: (context, state) => const PembukaPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          isAdmin: false,
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: Routes.beranda,
            builder: (context, state) => const BerandaPage(),
          ),
          GoRoute(
            path: Routes.peta,
            builder: (context, state) => const PetaPage(),
          ),
          GoRoute(
            path: Routes.lapor,
            builder: (context, state) => const LaporPage(),
          ),
          GoRoute(
            path: Routes.laporanSaya,
            builder: (context, state) => const LaporanSayaPage(),
          ),
          GoRoute(
            path: Routes.aspirasi,
            builder: (context, state) => const AspirasiPage(),
          ),
          GoRoute(
            path: Routes.profil,
            builder: (context, state) => const ProfilPage(),
          ),
          GoRoute(
            path: '/laporan/:id',
            builder: (context, state) => DetailLaporanPage(
              reportId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          isAdmin: true,
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: Routes.admin,
            builder: (context, state) => const DasborAdminPage(),
          ),
          GoRoute(
            path: Routes.adminLaporan,
            builder: (context, state) => const KelolaLaporanPage(),
          ),
          GoRoute(
            path: Routes.adminAspirasi,
            builder: (context, state) => const KelolaAspirasiPage(),
          ),
          GoRoute(
            path: Routes.adminPengaturan,
            builder: (context, state) => const PengaturanAdminPage(),
          ),
        ],
      ),
    ],
  );
}
