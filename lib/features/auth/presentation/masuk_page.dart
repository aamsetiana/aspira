// ============================================================================
// ASPIRA — Layar Masuk (Pemilik: @aamsetiana, Issue #2)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §4, §5.1, §7.1, §13 & desain FigCraft `Masuk / compact`
// Foto hero memudar halus ke latar aurora, formulir kaca tanpa kartu luar,
// tombol pil utama/sekunder, serta responsif 2 kolom untuk layar lebar (≥ 720).
// Tombol demo hanya tampil saat mode demo atau kredensial Supabase belum diisi.
// ============================================================================

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/supabase.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/auth_repository.dart';
import 'auth_validators.dart';
import 'widgets/google_sign_in_button.dart';

class MasukPage extends ConsumerStatefulWidget {
  const MasukPage({super.key});

  @override
  ConsumerState<MasukPage> createState() => _MasukPageState();
}

class _MasukPageState extends ConsumerState<MasukPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _submitting = false;
  bool _googleSubmitting = false;
  String? _errorMessage;

  bool get _busy => _submitting || _googleSubmitting;
  bool get _showDemoShortcuts => kDemoMode || !isSupabaseConfigured;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final result = await ref.read(authRepositoryProvider).signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    result.when(
      success: (profile) => context.go(
        profile.peran == UserRole.admin ? Routes.admin : Routes.beranda,
      ),
      failure: (error) => setState(() => _errorMessage = error.message),
    );
  }

  Future<void> _demoSignIn({required bool asAdmin}) async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final result = await ref.read(authRepositoryProvider).signIn(
      email: asAdmin ? 'admin@desa.id' : 'sari.wulandari@desa.id',
      password: 'demo',
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    result.when(
      success: (profile) => context.go(
        profile.peran == UserRole.admin ? Routes.admin : Routes.beranda,
      ),
      failure: (error) => setState(() => _errorMessage = error.message),
    );
  }

  Future<void> _signInWithGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _googleSubmitting = true;
      _errorMessage = null;
    });

    final result = await ref.read(authRepositoryProvider).signInWithGoogle();

    if (!mounted) return;
    setState(() => _googleSubmitting = false);

    result.when(
      success: (profile) {
        if (profile != null) {
          context.go(
            profile.peran == UserRole.admin ? Routes.admin : Routes.beranda,
          );
        }
      },
      failure: (error) => setState(() => _errorMessage = error.message),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final sentEmail = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
      ),
    );
    if (sentEmail == null || !mounted) return;

    final result = await ref
        .read(authRepositoryProvider)
        .resetPassword(email: sentEmail);

    if (!mounted) return;
    result.when(
      success: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tautan pemulihan telah dikirim ke $sentEmail.'),
        ),
      ),
      failure: (error) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      ),
    );
  }

  InputDecoration _glassInputDecoration({
    required AspiraThemeTokens tokens,
    required ColorScheme scheme,
    required String hintText,
    required IconData prefixIcon,
    required bool compactSpacing,
    Widget? suffixIcon,
  }) {
    final radius = BorderRadius.circular(16);
    final normalBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: tokens.glassBorder),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: scheme.error),
    );

    return InputDecoration(
      filled: true,
      fillColor: tokens.glass,
      hintText: hintText,
      hintStyle: TextStyle(
        fontSize: 14,
        color: tokens.textMuted.withValues(alpha: 0.72),
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: compactSpacing ? 12 : 16,
      ),
      prefixIcon: Icon(prefixIcon, size: 20, color: tokens.accent),
      suffixIcon: suffixIcon,
      border: normalBorder,
      enabledBorder: normalBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: tokens.accent, width: 1.5),
      ),
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
    );
  }

  Widget _buildFormContent(
    BuildContext context,
    AspiraThemeTokens tokens,
    ColorScheme scheme, {
    required bool compactSpacing,
  }) {
    final sectionGap = compactSpacing ? 10.0 : 20.0;
    final labelGap = compactSpacing ? 4.0 : 8.0;
    final glassButtonStyle = OutlinedButton.styleFrom(
      shape: const StadiumBorder(),
      minimumSize: const Size.fromHeight(48),
      backgroundColor: tokens.glass,
      foregroundColor: tokens.textPrimary,
      side: BorderSide(color: tokens.glassBorder),
      textStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Selamat datang',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: tokens.textPrimary,
            ),
          ),
          SizedBox(height: compactSpacing ? 2 : 4),
          Text(
            'Masuk dengan email dan kata sandi akun Anda.',
            style: TextStyle(
              fontSize: 14,
              color: tokens.textMuted,
            ),
          ),
          SizedBox(height: sectionGap),
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 20,
                    color: scheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: compactSpacing ? 8 : 16),
          ],
          _GlassFieldLabel(label: 'Email', color: tokens.textMuted),
          SizedBox(height: labelGap),
          TextFormField(
            controller: _emailController,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            style: TextStyle(fontSize: 14, color: tokens.textPrimary),
            decoration: _glassInputDecoration(
              tokens: tokens,
              scheme: scheme,
              hintText: 'Masukkan alamat email Anda',
              prefixIcon: Icons.person_outline_rounded,
              compactSpacing: compactSpacing,
            ),
            validator: AuthValidators.validateEmail,
          ),
          SizedBox(height: compactSpacing ? 8 : 16),
          _GlassFieldLabel(label: 'Kata sandi', color: tokens.textMuted),
          SizedBox(height: labelGap),
          TextFormField(
            controller: _passwordController,
            enabled: !_busy,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            style: TextStyle(fontSize: 14, color: tokens.textPrimary),
            decoration: _glassInputDecoration(
              tokens: tokens,
              scheme: scheme,
              hintText: 'Masukkan kata sandi Anda',
              prefixIcon: Icons.lock_outline_rounded,
              compactSpacing: compactSpacing,
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () => setState(
                  () => _obscurePassword = !_obscurePassword,
                ),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: tokens.textMuted,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Kata sandi wajib diisi.';
              }
              return null;
            },
          ),
          SizedBox(height: compactSpacing ? 0 : 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy ? null : _showForgotPasswordDialog,
              style: TextButton.styleFrom(
                foregroundColor: tokens.accent,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Lupa kata sandi?'),
            ),
          ),
          SizedBox(height: compactSpacing ? 4 : 10),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: tokens.accent.withValues(
                    alpha: tokens.isDark ? 0.22 : 0.26,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                minimumSize: Size.fromHeight(compactSpacing ? 50 : 56),
                backgroundColor: tokens.accent,
                foregroundColor: tokens.onAccent,
                elevation: 0,
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: _submitting
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tokens.onAccent,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Masuk'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 20),
                      ],
                    ),
            ),
          ),
          SizedBox(height: compactSpacing ? 8 : 12),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'atau',
                  style: TextStyle(
                    fontSize: 12,
                    color: tokens.textMuted,
                  ),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          SizedBox(height: compactSpacing ? 8 : 12),
          GoogleSignInButton(
            onPressed: _busy ? null : _signInWithGoogle,
            loading: _googleSubmitting,
            height: compactSpacing ? 48 : 52,
          ),
          SizedBox(height: compactSpacing ? 8 : 12),
          OutlinedButton(
            onPressed: _busy ? null : () => context.go(Routes.daftar),
            style: glassButtonStyle,
            child: const Text('Belum punya akun? Daftar'),
          ),
          if (_showDemoShortcuts) ...[
            SizedBox(height: compactSpacing ? 12 : 18),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'Mode demo lokal',
                    style: TextStyle(
                      fontSize: 12,
                      color: tokens.textMuted,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            SizedBox(height: compactSpacing ? 10 : 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _demoSignIn(asAdmin: false),
              style: glassButtonStyle,
              icon: Icon(Icons.person_rounded, size: 18, color: tokens.accent),
              label: const Text('Masuk Demo sebagai Warga'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _demoSignIn(asAdmin: true),
              style: glassButtonStyle,
              icon: Icon(
                Icons.admin_panel_settings_rounded,
                size: 18,
                color: tokens.accent,
              ),
              label: const Text('Masuk Demo sebagai Admin'),
            ),
          ],
          SizedBox(height: compactSpacing ? 14 : 18),
          const EmergencyNoticeBanner(),
        ],
      ),
    );
  }

  Widget _buildCompactLayout(
    BuildContext context,
    BoxConstraints constraints,
    AspiraThemeTokens tokens,
    ColorScheme scheme,
  ) {
    final topSafe = MediaQuery.paddingOf(context).top;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final heroHeight = (constraints.maxHeight * 0.48).clamp(320.0, 420.0);
    final badgeTop = math.max(topSafe + 40, heroHeight * 0.22);

    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: heroHeight,
                child: _FadingHeroPhoto(height: heroHeight),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: heroHeight * 0.72,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(24, badgeTop, 24, 12),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AspiraHeroBadge(),
                          SizedBox(height: 10),
                          Text(
                            'Suara warga,\nterjawab.',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              height: 1.21,
                              letterSpacing: -0.6,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      18,
                      24,
                      math.max(24, bottomSafe + 16),
                    ),
                    child: _buildFormContent(
                      context,
                      tokens,
                      scheme,
                      compactSpacing: false,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: topSafe + 8,
          right: 16,
          child: const _ThemeToggleButton(overPhoto: true),
        ),
      ],
    );
  }

  Widget _buildWideLayout(
    BuildContext context,
    AspiraThemeTokens tokens,
    ColorScheme scheme,
  ) {
    return SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 0, 20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _FadingHeroPhoto(
                        borderRadius: BorderRadius.circular(28),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const _AspiraHeroBadge(),
                            const SizedBox(height: 14),
                            const Text(
                              'Suara warga,\nterjawab.',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w600,
                                height: 1.18,
                                letterSpacing: -0.7,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Laporkan masalah lingkungan dan pantau tindak lanjut bersama.',
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 6,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(32, 16, 32, 20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: _buildFormContent(
                        context,
                        tokens,
                        scheme,
                        compactSpacing: true,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Positioned(
            top: 12,
            right: 16,
            child: _ThemeToggleButton(overPhoto: false),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AspiraThemeTokens.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 720) {
              return _buildWideLayout(context, tokens, scheme);
            }
            return _buildCompactLayout(context, constraints, tokens, scheme);
          },
        ),
      ),
    );
  }
}

class _FadingHeroPhoto extends StatelessWidget {
  const _FadingHeroPhoto({this.height, this.borderRadius});

  final double? height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/images/foto-kota.jpg',
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3E294D), Color(0xFF1A1221)],
          ),
        ),
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x240E0C13), Color(0xCC0E0C13)],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.54, 0.6012, 0.666, 0.72, 1.0],
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFFFFFFF),
            Color(0xB8FFFFFF),
            Color(0x2EFFFFFF),
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
          ],
        ).createShader(bounds),
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.00, 0.16, 0.30, 0.46, 0.56, 0.66, 0.78],
                  colors: [
                    Color(0x000E0C13),
                    Color(0x380E0C13),
                    Color(0xB80E0C13),
                    Color(0xD90E0C13),
                    Color(0xCC0E0C13),
                    Color(0x660E0C13),
                    Color(0x000E0C13),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AspiraHeroBadge extends StatelessWidget {
  const _AspiraHeroBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x38FFFFFF)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.campaign_rounded, size: 14, color: Colors.white),
          SizedBox(width: 8),
          Text(
            'ASPIRA',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeToggleButton extends ConsumerWidget {
  const _ThemeToggleButton({required this.overPhoto});

  final bool overPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final fill = overPhoto ? const Color(0x47120E18) : tokens.glass;
    final borderColor =
        overPhoto ? const Color(0x4DFFFFFF) : tokens.glassBorder;
    final iconColor = overPhoto ? Colors.white : tokens.textPrimary;

    return Tooltip(
      message: isDark ? 'Ubah ke Mode Cerah' : 'Ubah ke Mode Gelap',
      child: Material(
        color: fill,
        shape: CircleBorder(
          side: BorderSide(color: borderColor),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => ref
              .read(themeModeProvider.notifier)
              .toggleLightDark(brightness),
          child: SizedBox(
            width: 48,
            height: 48,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) => RotationTransition(
                turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(isDark),
                size: 22,
                color: iconColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassFieldLabel extends StatelessWidget {
  const _GlassFieldLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Lupa kata sandi'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan email terdaftar Anda. Kami akan mengirimkan tautan pemulihan kata sandi.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'Masukkan email terdaftar Anda',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: AuthValidators.validateEmail,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_emailController.text.trim());
            }
          },
          child: const Text('Kirim Tautan'),
        ),
      ],
    );
  }
}
