// ============================================================================
// ASPIRA — Layar Profil Warga (Pemilik: @BadotBae, Issue #7)
// ----------------------------------------------------------------------------
// Adaptif compact (< 600 px) & expanded (>= 600 px) dengan kartu identitas
// berfoto, statistik terpisah, ringkasan informasi pribadi, edit profil,
// ubah kata sandi, menu pengaturan, & konfirmasi keluar.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/result.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../aspirations/data/aspiration_repository.dart';
import '../../reports/data/report_repository.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';
import '../data/auth_repository.dart';
import 'auth_validators.dart';
import 'edit_profil_page.dart';

class ProfilPage extends ConsumerWidget {
  const ProfilPage({super.key});

  Future<void> _openEditProfil(BuildContext context) async {
    final result = await openEditProfilPage(context);
    if (result == null || !context.mounted) return;
    final pendingEmail = result.pendingEmailConfirmation;
    final message = pendingEmail != null
        ? 'Profil diperbarui. Cek kotak masuk $pendingEmail untuk konfirmasi email baru.'
        : 'Profil berhasil diperbarui.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _showChangePasswordDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diperbarui.')),
      );
    }
  }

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

    final displayName = profile?.nama ?? 'Warga';
    final displayEmail = profile?.email ?? '-';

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
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/foto-kota.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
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
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 184),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: WargaInitialsAvatar(
                                    name: displayName,
                                    avatarUrl: profile?.avatarUrl,
                                    size: 56,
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
                            const SizedBox(height: 18),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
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
                          ],
                        ),
                      ),
                    ),
                  ],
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
                      icon: Icons.manage_accounts_outlined,
                      title: 'Edit profil',
                      onTap: () => _openEditProfil(context),
                    ),
                    Divider(height: 1, color: p.glassBorder),
                    _ProfileMenuTile(
                      icon: Icons.lock_outline_rounded,
                      title: 'Ubah kata sandi',
                      onTap: () => _showChangePasswordDialog(context, ref),
                    ),
                    Divider(height: 1, color: p.glassBorder),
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
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      WargaGlassIconButton(
                        key: const ValueKey('profil-edit-header-btn'),
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit profil',
                        onPressed: () => _openEditProfil(context),
                      ),
                    ],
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
              fontFeatures: const [FontFeature.tabularFigures()],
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

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog();

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _saving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .updatePassword(newPassword: _passwordController.text);

    if (!mounted) return;
    switch (result) {
      case Success<void>():
        Navigator.of(context).pop(true);
      case Failure<void>(:final error):
        setState(() {
          _saving = false;
          _errorMessage = error.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final p = WargaPalette.of(context);

    return AlertDialog(
      backgroundColor: p.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: p.glassBorder),
      ),
      title: Text(
        'Ubah kata sandi',
        style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Masukkan kata sandi baru minimal 8 karakter untuk akun Anda.',
                style: TextStyle(color: p.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('ubah-sandi-baru'),
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Kata sandi baru',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  errorMaxLines: 2,
                ),
                validator: AuthValidators.validatePassword,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('ubah-sandi-konfirmasi'),
                controller: _confirmController,
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Konfirmasi kata sandi baru',
                  prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: _obscureConfirm
                        ? 'Tampilkan konfirmasi kata sandi'
                        : 'Sembunyikan konfirmasi kata sandi',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                  errorMaxLines: 2,
                ),
                validator: (value) => AuthValidators.validateConfirmPassword(
                  value,
                  _passwordController.text,
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: tokens.destructive, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const ValueKey('ubah-sandi-simpan'),
          style: FilledButton.styleFrom(
            backgroundColor: p.accent,
            foregroundColor: p.onAccent,
          ),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: p.onAccent,
                  ),
                )
              : const Text('Simpan kata sandi'),
        ),
      ],
    );
  }
}
