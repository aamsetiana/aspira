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
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Rute aplikasi. Dikumpulkan di satu tempat agar mudah diaudit.
abstract final class Routes {
  static const masuk = '/masuk';
  static const beranda = '/beranda';
  static const peta = '/peta';
  static const lapor = '/lapor';
  static const aspirasi = '/aspirasi';
  static const profil = '/profil';
  static const admin = '/admin';
  static const adminLaporan = '/admin/laporan';
  static const adminAspirasi = '/admin/aspirasi';

  static String detailLaporan(String id) => '/laporan/$id';
}

/// Status sesi ringkas yang dibutuhkan router.
///
/// Sengaja tidak bergantung pada tipe Supabase agar router mudah diuji
/// dengan data palsu.
class AuthState {
  const AuthState({this.userId, this.isAdmin = false, this.loading = true});

  final String? userId;
  final bool isAdmin;
  final bool loading;

  bool get isSignedIn => userId != null;
}

/// Membangun router. [authState] dibaca ulang setiap kali sesi berubah.
GoRouter buildRouter(ValueListenable<AuthState> authState) {
  return GoRouter(
    initialLocation: Routes.beranda,
    refreshListenable: authState,
    redirect: (context, state) {
      final auth = authState.value;
      final loc = state.matchedLocation;
      final isAuthRoute = loc == Routes.masuk;

      // Selama sesi masih dimuat, jangan memutuskan apa pun: mencegah
      // "kedipan" ke halaman masuk bagi pengguna yang sebenarnya sudah login.
      if (auth.loading) return null;

      if (!auth.isSignedIn) {
        return isAuthRoute ? null : Routes.masuk;
      }

      // Sudah masuk tetapi membuka halaman masuk → arahkan ke beranda.
      if (isAuthRoute) return Routes.beranda;

      // Warga yang membuka /admin/* → tolak di lapisan UI.
      // (Database tetap menolak lewat RLS walaupun ini dilewati.)
      final isAdminRoute = loc.startsWith('/admin');
      if (isAdminRoute && !auth.isAdmin) return Routes.beranda;

      return null;
    },
    routes: [
      // Rute diisi bertahap. Fondasi ini sengaja hanya memuat halaman
      // placeholder agar `flutter run` bisa dijalankan di keenam platform
      // sejak minggu 1.
      GoRoute(
        path: Routes.masuk,
        builder: (context, state) => const PlaceholderPage(title: 'Masuk'),
      ),
      GoRoute(
        path: Routes.beranda,
        builder: (context, state) => const PlaceholderPage(title: 'Beranda'),
      ),
      GoRoute(
        path: Routes.peta,
        builder: (context, state) => const PlaceholderPage(title: 'Peta'),
      ),
      GoRoute(
        path: Routes.lapor,
        builder: (context, state) => const PlaceholderPage(title: 'Buat Laporan'),
      ),
      GoRoute(
        path: Routes.aspirasi,
        builder: (context, state) => const PlaceholderPage(title: 'Aspirasi'),
      ),
      GoRoute(
        path: Routes.profil,
        builder: (context, state) => const PlaceholderPage(title: 'Profil'),
      ),
      GoRoute(
        path: '/laporan/:id',
        builder: (context, state) => PlaceholderPage(
          title: 'Detail Laporan ${state.pathParameters['id']}',
        ),
      ),
      GoRoute(
        path: Routes.admin,
        builder: (context, state) => const PlaceholderPage(title: 'Dasbor Admin'),
      ),
      GoRoute(
        path: Routes.adminLaporan,
        builder: (context, state) => const PlaceholderPage(title: 'Kelola Laporan'),
      ),
      GoRoute(
        path: Routes.adminAspirasi,
        builder: (context, state) => const PlaceholderPage(title: 'Kelola Aspirasi'),
      ),
    ],
  );
}

/// Halaman sementara. Diganti per fitur pada minggu 2–5.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Text(title, style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}
