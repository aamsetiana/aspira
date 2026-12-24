// ============================================================================
// ASPIRA — Layar Masuk (Pemilik: @aamsetiana, Issue #2)
// ----------------------------------------------------------------------------
// Kerangka awal: tombol demo Warga & Admin langsung bekerja memakai
// InMemoryAuthRepository agar seluruh tim bisa menguji alur masing-masing.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/auth_repository.dart';

class MasukPage extends ConsumerWidget {
  const MasukPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'ASPIRA',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lapor Warga dan Aspirasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: () async {
                      final result = await ref
                          .read(authRepositoryProvider)
                          .signIn(
                            email: 'sari.wulandari@desa.id',
                            password: 'demo',
                          );
                      if (!context.mounted) return;
                      result.when(
                        success: (p) => context.go(
                          p.peran == UserRole.admin
                              ? Routes.admin
                              : Routes.beranda,
                        ),
                        failure: (e) => ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message))),
                      );
                    },
                    icon: const Icon(Icons.person_rounded),
                    label: const Text('Masuk Demo sebagai Warga'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final result = await ref
                          .read(authRepositoryProvider)
                          .signIn(email: 'admin@desa.id', password: 'demo');
                      if (!context.mounted) return;
                      result.when(
                        success: (_) => context.go(Routes.admin),
                        failure: (e) => ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message))),
                      );
                    },
                    icon: const Icon(Icons.admin_panel_settings_rounded),
                    label: const Text('Masuk Demo sebagai Admin'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => context.go(Routes.daftar),
                    child: const Text('Belum punya akun? Daftar'),
                  ),
                  const SizedBox(height: 24),
                  const EmergencyNoticeBanner(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
