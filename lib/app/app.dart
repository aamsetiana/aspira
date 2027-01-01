// ============================================================================
// ASPIRA — Widget akar
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.4, §7.3
// ============================================================================

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/supabase.dart';
import '../features/auth/data/auth_repository.dart';
import '../shared/models/enums.dart';
import '../shared/models/profile.dart';
import '../shared/providers/theme_provider.dart';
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
    final waitForRemoteSession = !kDemoMode && isSupabaseConfigured;
    final initial = ref.read(authRepositoryProvider).currentProfile;
    _authState = ValueNotifier(
      waitForRemoteSession
          ? const AuthState(loading: true)
          : _toAuthState(initial),
    );
    _router = buildRouter(_authState);
  }

  AuthState _toAuthState(Profile? profile) {
    return AuthState(
      userId: profile?.id,
      isAdmin: profile?.peran == UserRole.admin,
      loading: false,
      passwordRecovery:
          ref.read(authRepositoryProvider).isPasswordRecoveryPending,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _authState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<Profile?>>(authProfileStreamProvider, (_, next) {
      if (next.hasValue) {
        _authState.value = _toAuthState(next.value);
      } else if (next.hasError) {
        _authState.value = AuthState(
          loading: false,
          passwordRecovery:
              ref.read(authRepositoryProvider).isPasswordRecoveryPending,
        );
      }
    });
    ref.listen<AsyncValue<bool>>(passwordRecoveryStreamProvider, (_, next) {
      if (!next.hasValue) return;
      final recovery = next.value ?? false;
      if (_authState.value.loading && !recovery) return;
      _authState.value = _toAuthState(
        ref.read(authRepositoryProvider).currentProfile,
      );
    });

    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'Lapor Warga dan Aspirasi',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: themeMode,
      themeAnimationDuration: const Duration(milliseconds: 420),
      themeAnimationCurve: Curves.easeInOutCubic,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final overlay =
            (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: _router,
    );
  }
}
