// ============================================================================
// ASPIRA — Pengaturan Panel Admin (Pemilik: @lesmanafadel, Issue #10)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../auth/data/auth_repository.dart';

class PengaturanAdminPage extends ConsumerWidget {
  const PengaturanAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Panel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_rounded),
                  title: const Text('Ganti tema (Terang / Gelap)'),
                  subtitle: Text('Saat ini: ${themeMode.name}'),
                  onTap: () =>
                      ref.read(themeModeProvider.notifier).toggleLightDark(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Keluar'),
                  onTap: () async {
                    await ref.read(authRepositoryProvider).signOut();
                    if (context.mounted) context.go(Routes.masuk);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
