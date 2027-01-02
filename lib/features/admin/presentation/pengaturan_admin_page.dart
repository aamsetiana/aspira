// ============================================================================
// ASPIRA — Pengaturan Panel Admin (selaras FigCraft 04 · Layar Admin)
// ----------------------------------------------------------------------------
// Hanya menampilkan profil petugas rill dari `currentProfileProvider`.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import 'widgets/admin_ui.dart';

class PengaturanAdminPage extends ConsumerWidget {
  const PengaturanAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compactWindow = MediaQuery.sizeOf(context).width < kBreakpointMedium;
    final bottomPad = adminBottomPadding(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              final hPad = compactWindow ? 16.0 : 24.0;

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(hPad, 16, hPad, bottomPad),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AdminPageHeader(
                          title: 'Pengaturan panel',
                          subtitle:
                              'Profil wilayah, kebijakan tanggapan, dan akun petugas',
                          compact: compactWindow,
                        ),
                        const SizedBox(height: 20),
                        if (wide)
                          const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Column(
                                  children: [
                                    _ActiveRegionCard(),
                                    SizedBox(height: 16),
                                    _PanelAppearanceCard(),
                                  ],
                                ),
                              ),
                              SizedBox(width: 20),
                              Expanded(
                                flex: 6,
                                child: _ActiveOfficerCard(),
                              ),
                            ],
                          )
                        else
                          const Column(
                            children: [
                              _ActiveOfficerCard(),
                              SizedBox(height: 16),
                              _ActiveRegionCard(),
                              SizedBox(height: 16),
                              _PanelAppearanceCard(),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ActiveRegionCard extends StatelessWidget {
  const _ActiveRegionCard();

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return AspiraGlassCard(
      borderRadius: 28,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminSectionLabel('Wilayah aktif'),
          const SizedBox(height: 12),
          Text(
            'Desa Cantilan',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kec. Japara · Kab. Kuningan · Panel aspirasi aktif',
            style: TextStyle(fontSize: 13, color: tokens.textMuted),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: tokens.glassBorder),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Batas waktu tanggapan usulan',
                  style: TextStyle(fontSize: 13, color: tokens.textMuted),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: tokens.statusSelesai.bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: tokens.statusSelesai.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: tokens.statusSelesai.fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '7 hari kerja',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.statusSelesai.fg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelAppearanceCard extends ConsumerWidget {
  const _PanelAppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return AspiraGlassCard(
      roseTint: true,
      borderRadius: 28,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminSectionLabel('Tampilan panel'),
          const SizedBox(height: 10),
          Text(
            'Ganti mode Gelap / Cerah langsung untuk seluruh tampilan panel. Saat ini: ${isDark ? 'Gelap' : 'Cerah'}.',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 48),
            ),
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggleLightDark(brightness),
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 18,
            ),
            label: const Text('Ganti mode tampilan'),
          ),
        ],
      ),
    );
  }
}

class _ActiveOfficerCard extends ConsumerWidget {
  const _ActiveOfficerCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final profile = ref.watch(currentProfileProvider);
    final name = profile?.nama ?? 'Admin';
    final email = profile?.email ?? '-';

    return AspiraGlassCard(
      borderRadius: 28,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminSectionLabel('Akun petugas aktif'),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tokens.accentContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.glassBorder),
                ),
                child: Center(
                  child: Text(
                    adminInitials(name),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: tokens.onAccentContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: tokens.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.statusSelesai.bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: tokens.statusSelesai.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: tokens.statusSelesai.fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Aktif',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.statusSelesai.fg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: tokens.glassBorder),
          const SizedBox(height: 14),
          _MetaRow(label: 'Peran', value: 'Admin / Verifikator'),
          const SizedBox(height: 10),
          _MetaRow(label: 'Akses panel', value: 'Laporan & Aspirasi'),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.destructive,
              side: BorderSide(
                color: tokens.destructive.withValues(alpha: 0.45),
              ),
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 48),
            ),
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) {
                GoRouter.maybeOf(context)?.go(Routes.masuk);
              }
            },
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Keluar dari panel'),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: tokens.textMuted)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
