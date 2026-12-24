// ============================================================================
// ASPIRA — Layar Profil Warga (Pemilik: @BadotBae, Issue #7)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../shared/providers/theme_provider.dart';
import '../data/auth_repository.dart';

class ProfilPage extends ConsumerWidget {
  const ProfilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final themeMode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
              title: Text(profile?.nama ?? 'Warga ASPIRA'),
              subtitle: Text(profile?.email ?? 'Akun Warga'),
            ),
          ),
          const SizedBox(height: 12),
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
                  leading: const Icon(Icons.assignment_outlined),
                  title: const Text('Laporan saya'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go(Routes.laporanSaya),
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
          const SizedBox(height: 16),
          const Text(
            'Kerangka halaman Profil (Issue #7 — @BadotBae).',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
