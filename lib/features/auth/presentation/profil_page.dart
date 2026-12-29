// ============================================================================
// ASPIRA — Layar Profil Warga (Pemilik: @BadotBae, Issue #7)
// ----------------------------------------------------------------------------
// Adaptif compact (< 600 px) & expanded (>= 600 px) dengan kartu identitas
// berfoto, 3 kotak statistik terpisah, menu pengaturan, & konfirmasi keluar.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../aspirations/data/aspiration_repository.dart';
import '../../reports/data/report_repository.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';
import '../data/auth_repository.dart';

class ProfilPage extends ConsumerWidget {
  const ProfilPage({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final p = WargaPalette.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.glassBorder),
        ),
        title: Text(
          'Keluar dari akun?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Anda dapat masuk kembali kapan saja menggunakan akun warga Anda.',
          style: TextStyle(color: p.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, keluar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authRepositoryProvider).signOut();
      if (context.mounted) context.go(Routes.masuk);
    }
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'W';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final myReports = ref.watch(myReportsProvider).value ?? const <Report>[];
    final aspirations = ref
            .watch(aspirationsListProvider(AspirationSort.terbaru))
            .value ??
        const <Aspiration>[];
    final p = WargaPalette.of(context);

    final totalReports = myReports.length;
    final totalSupports =
        myReports.fold<int>(0, (sum, r) => sum + r.jumlahDukungan);
    final myAspirationsCount = profile == null
        ? aspirations.length
        : aspirations.where((a) => a.pembuatId == profile.id).length;

    final displayName = profile?.nama ?? 'Sari Wulandari';
    final displayEmail = profile?.email ?? 'sari.wulandari@desa.id';

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: ResponsiveBuilder(
            builder: (context, size) {
              final wide = size.useWideLayout;

              final identityCard = ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: SizedBox(
                  height: 184,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/foto-kota.jpg',
                        fit: BoxFit.cover,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x77120C18),
                              Color(0xCC120C18),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    _initials(displayName),
                                    style: const TextStyle(
                                      color: Color(0xFF1A1420),
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x3316A34A),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: const Color(0x6616A34A),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 3.5,
                                        backgroundColor: Color(0xFF4ADE80),
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Terverifikasi',
                                        style: TextStyle(
                                          color: Color(0xFF4ADE80),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$displayEmail · ${profile?.peran.label ?? 'Warga'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final statsRow = Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      value: '$totalReports',
                      label: 'Laporan',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBox(
                      value: '$totalSupports',
                      label: 'Dukungan',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBox(
                      value: '$myAspirationsCount',
                      label: 'Usulan',
                    ),
                  ),
                ],
              );

              final menuCard = WargaGlassCard(
                padding: EdgeInsets.zero,
                borderRadius: 26,
                child: Column(
                  children: [
                    _ProfileMenuTile(
                      icon: p.isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      title: 'Ganti tema (Gelap / Cerah)',
                      trailingText: p.isDark ? 'Gelap' : 'Cerah',
                      animateIcon: true,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .toggleLightDark(Theme.of(context).brightness),
                    ),
                    Divider(height: 1, color: p.glassBorder),
                    _ProfileMenuTile(
                      icon: Icons.description_outlined,
                      title: 'Laporan saya',
                      onTap: () => context.go(Routes.laporanSaya),
                    ),
                    Divider(height: 1, color: p.glassBorder),
                    _ProfileMenuTile(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notifikasi',
                      onTap: () => openNotificationsPage(context, myReports),
                    ),
                    Divider(height: 1, color: p.glassBorder),
                    _ProfileMenuTile(
                      icon: Icons.help_outline_rounded,
                      title: 'Bantuan & darurat',
                      onTap: () => showEmergencyHelpDialog(context),
                    ),
                    Divider(height: 1, color: p.glassBorder),
                    _ProfileMenuTile(
                      icon: Icons.logout_rounded,
                      title: 'Keluar',
                      isDestructive: true,
                      onTap: () => _confirmSignOut(context, ref),
                    ),
                  ],
                ),
              );

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  wide ? 24 : 16,
                  wide ? 18 : 12,
                  wide ? 24 : 16,
                  wide ? 32 : 108,
                ),
                children: [
                  Text(
                    'Profil',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Akun warga terverifikasi',
                    style: TextStyle(color: p.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            children: [
                              identityCard,
                              const SizedBox(height: 14),
                              statsRow,
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(flex: 6, child: menuCard),
                      ],
                    )
                  else ...[
                    identityCard,
                    const SizedBox(height: 14),
                    statsRow,
                    const SizedBox(height: 16),
                    menuCard,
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

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      borderRadius: 22,
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: p.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.animateIcon = false,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final bool animateIcon;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final p = WargaPalette.of(context);
    final destructiveColor = tokens.destructive;
    final iconColor = isDestructive ? destructiveColor : p.textPrimary;

    final iconWidget = animateIcon
        ? AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, anim) => RotationTransition(
              turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Icon(
              icon,
              key: ValueKey(icon),
              color: iconColor,
              size: 20,
            ),
          )
        : Icon(icon, color: iconColor, size: 20);

    return ListTile(
      minVerticalPadding: 14,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDestructive
              ? destructiveColor.withValues(alpha: 0.16)
              : p.glassStrong,
          borderRadius: BorderRadius.circular(12),
        ),
        child: iconWidget,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? destructiveColor : p.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailingText == null
          ? Icon(Icons.chevron_right_rounded, color: p.textMuted)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.accentContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    trailingText!,
                    style: TextStyle(
                      color: tokens.onAccentContainer,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: p.textMuted),
              ],
            ),
      onTap: onTap,
    );
  }
}
