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
import 'package:material_ui/material_ui.dart';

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

/// Transisi halaman halus yang menghormati pengaturan Reduce Motion sistem.
CustomTransitionPage<T> _smoothPage<T>(
  GoRouterState state,
  Widget child, {
  bool slideFromRight = false,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      if (reduceMotion) {
        return FadeTransition(opacity: curved, child: child);
      }

      if (slideFromRight) {
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      }

      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Kontainer cabang `StatefulShellRoute` dengan crossfade + slide terarah
/// berbasis GPU, menjaga seluruh state cabang (peta, posisi scroll, tab) tetap
/// hidup saat pengguna berpindah menu.
class _AnimatedBranchContainer extends StatefulWidget {
  const _AnimatedBranchContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<_AnimatedBranchContainer> createState() =>
      _AnimatedBranchContainerState();
}

class _AnimatedBranchContainerState extends State<_AnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _previousIndex;
  double _direction = 1.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: 1.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _previousIndex = null);
        }
      });
  }

  @override
  void didUpdateWidget(covariant _AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1.0 : -1.0;
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      _controller.duration = Duration(milliseconds: reduceMotion ? 140 : 260);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _buildBranch(i, reduceMotion),
      ],
    );
  }

  Widget _buildBranch(int index, bool reduceMotion) {
    final isActive = index == widget.currentIndex;
    final isPrevious = index == _previousIndex;

    return KeyedSubtree(
      key: ValueKey('branch-$index'),
      child: Offstage(
        offstage: !isActive && !isPrevious,
        child: TickerMode(
          enabled: isActive,
          child: IgnorePointer(
            ignoring: !isActive,
            child: AnimatedBuilder(
              animation: _controller,
              child: widget.children[index],
              builder: (context, child) {
                if (!_controller.isAnimating || (!isActive && !isPrevious)) {
                  return child!;
                }
                final t = _controller.value;
                if (isActive) {
                  final fade = Curves.easeOutCubic.transform(
                    ((t - 0.08) / 0.92).clamp(0.0, 1.0),
                  );
                  final dx = reduceMotion
                      ? 0.0
                      : (1.0 - Curves.easeOutCubic.transform(t)) *
                            20.0 *
                            _direction;
                  return Opacity(
                    opacity: fade,
                    child: Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    ),
                  );
                }

                final fadeOut = 1.0 -
                    Curves.easeOut.transform((t / 0.72).clamp(0.0, 1.0));
                final dx = reduceMotion
                    ? 0.0
                    : -Curves.easeOutCubic.transform(t) * 14.0 * _direction;
                return Opacity(
                  opacity: fadeOut,
                  child: Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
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
        pageBuilder: (context, state) =>
            _smoothPage(state, const PembukaPage()),
      ),
      GoRoute(
        path: Routes.pembuka,
        pageBuilder: (context, state) =>
            _smoothPage(state, const PembukaPage()),
      ),
      GoRoute(
        path: Routes.masuk,
        pageBuilder: (context, state) => _smoothPage(state, const MasukPage()),
      ),
      GoRoute(
        path: Routes.daftar,
        pageBuilder: (context, state) => _smoothPage(state, const DaftarPage()),
      ),
      GoRoute(
        path: Routes.aturUlangSandi,
        pageBuilder: (context, state) =>
            _smoothPage(state, const AturUlangSandiPage()),
      ),
      GoRoute(
        path: Routes.loginCallback,
        pageBuilder: (context, state) =>
            _smoothPage(state, const PembukaPage()),
      ),
      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) =>
            _AnimatedBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        builder: (context, state, navigationShell) => AppShell(
          isAdmin: false,
          currentLocation: state.uri.path.isNotEmpty
              ? state.uri.path
              : state.matchedLocation,
          navigationShell: navigationShell,
          child: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.beranda,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: BerandaPage()),
              ),
              GoRoute(
                path: Routes.laporanSaya,
                pageBuilder: (context, state) => _smoothPage(
                  state,
                  const LaporanSayaPage(),
                  slideFromRight: true,
                ),
              ),
              GoRoute(
                path: '/laporan/:id',
                pageBuilder: (context, state) => _smoothPage(
                  state,
                  DetailLaporanPage(reportId: state.pathParameters['id']!),
                  slideFromRight: true,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.peta,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: PetaPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.lapor,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: LaporPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.aspirasi,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: AspirasiPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profil,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: ProfilPage()),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) =>
            _AnimatedBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        builder: (context, state, navigationShell) => AppShell(
          isAdmin: true,
          currentLocation: state.uri.path.isNotEmpty
              ? state.uri.path
              : state.matchedLocation,
          navigationShell: navigationShell,
          child: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.admin,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: DasborAdminPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminLaporan,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: KelolaLaporanPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminAspirasi,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: KelolaAspirasiPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.adminPengaturan,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: PengaturanAdminPage()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
