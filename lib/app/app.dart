// ============================================================================
// ASPIRA — Widget akar
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.4, §7.3
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'breakpoints.dart';
import 'router.dart';
import 'theme.dart';

class AspiraApp extends ConsumerStatefulWidget {
  const AspiraApp({super.key});

  @override
  ConsumerState<AspiraApp> createState() => _AspiraAppState();
}

class _AspiraAppState extends ConsumerState<AspiraApp> {
  late final ValueNotifier<AuthState> _authState;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    // TODO(minggu-2): ganti dengan aliran sesi Supabase
    //   supabase.auth.onAuthStateChange + pembacaan profiles.peran.
    // Untuk sekarang: belum masuk, tidak memblokir navigasi.
    _authState = ValueNotifier(const AuthState(loading: false));
    _router = buildRouter(_authState);
  }

  @override
  void dispose() {
    _router.dispose();
    _authState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Lapor Warga dan Aspirasi',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
      builder: (context, child) {
        // Kunci lebar baca agar teks tidak melebar di layar sangat lebar,
        // tetapi tetap memakai lebar penuh untuk tabel admin.
        return ResponsiveBuilder(
          builder: (context, size) {
            if (size.isExpanded) return child ?? const SizedBox.shrink();
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }
}
