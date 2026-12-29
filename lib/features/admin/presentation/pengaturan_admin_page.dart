// ============================================================================
// ASPIRA — Pengaturan Panel Admin (Pemilik: @lesmanafadel, Issue #10)
// ----------------------------------------------------------------------------
// Selaras dengan desain FigCraft `04 · Layar Admin — 4 · Pengaturan panel`:
// Obsidian Plum / Pearl Mauve Glass, kartu Wilayah Aktif, Tampilan Panel,
// Akun Admin & akses cepat.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/area_bounds.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../auth/data/auth_repository.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';

class PengaturanAdminPage extends ConsumerWidget {
  const PengaturanAdminPage({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Panel Admin?'),
        content: const Text(
          'Anda perlu masuk kembali menggunakan akun admin untuk mengelola laporan dan aspirasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
      if (context.mounted) context.go(Routes.masuk);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final profile = ref.watch(currentProfileProvider);
    final scheme = Theme.of(context).colorScheme;
    final p = WargaPalette.of(context);

    final wilayahCard = WargaGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WILAYAH AKTIF',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Desa Cantilan',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Koordinat pusat: ${SimulationAreaBounds.centerLat.toStringAsFixed(4)}, '
            '${SimulationAreaBounds.centerLng.toStringAsFixed(4)}',
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: p.glassBorder),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Batas waktu tanggapan usulan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: StatusColors.selesai.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '7 hari kerja',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: StatusColors.selesai,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final themeCard = WargaGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TAMPILAN PANEL',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ganti mode Gelap / Cerah langsung untuk semua layar.',
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Terang'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Gelap'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('Sistem'),
                ),
              ],
              selected: {themeMode},
              onSelectionChanged: (selection) {
                ref
                    .read(themeModeProvider.notifier)
                    .setThemeMode(selection.first);
              },
            ),
          ),
        ],
      ),
    );

    final accountCard = WargaGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PETUGAS VERIFIKATOR',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: p.accentContainer,
                child: Icon(
                  Icons.admin_panel_settings_rounded,
                  color: p.onAccentContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?.nama ?? 'Admin Desa Cantilan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Peran: ${profile?.peran.label ?? 'Admin'} · Desa Cantilan',
                      style: TextStyle(fontSize: 13, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: StatusColors.selesai.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Aktif',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: StatusColors.selesai,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: p.glassBorder),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.dashboard_outlined),
            title: const Text('Buka Dasbor Ringkasan'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.go(Routes.admin),
          ),
          Divider(height: 1, color: p.glassBorder),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.assignment_outlined),
            title: const Text('Buka Kelola Laporan'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.go(Routes.adminLaporan),
          ),
          Divider(height: 1, color: p.glassBorder),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.forum_outlined),
            title: const Text('Buka Kelola Aspirasi'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.go(Routes.adminAspirasi),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmSignOut(context, ref),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                shape: const StadiumBorder(),
              ),
              icon: Icon(Icons.logout_rounded, color: scheme.error),
              label: Text(
                'Keluar dari Akun',
                style: TextStyle(color: scheme.error),
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: ResponsiveBuilder(
            builder: (context, size) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pengaturan Panel',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Profil wilayah, kebijakan tanggapan, dan tampilan panel.',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      WargaGlassIconButton(
                        icon: p.isDark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        tooltip: 'Ganti mode tema',
                        onPressed: () => ref
                            .read(themeModeProvider.notifier)
                            .toggleLightDark(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (size.isExpanded)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              wilayahCard,
                              const SizedBox(height: 16),
                              themeCard,
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(child: accountCard),
                      ],
                    )
                  else ...[
                    wilayahCard,
                    const SizedBox(height: 12),
                    themeCard,
                    const SizedBox(height: 12),
                    accountCard,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
