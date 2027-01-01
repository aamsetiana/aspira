// ============================================================================
// ASPIRA — Layar Masuk (Pemilik: @aamsetiana, Issue #2)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §4, §5.1, §7.1, §13 & desain FigCraft `Masuk / compact`
// Emblem orb kaca bercahaya ASPIRA di atas latar titik-halus & pendaran radial
// Obsidian Plum (Gelap) / Pearl Mauve (Cerah), formulir minimalis tanpa kartu
// luar pada compact dan kartu kaca terpusat elegan pada layar lebar (≥ 720).
// ============================================================================

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme.dart';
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

  InputDecoration _minimalInputDecoration({
    required AspiraThemeTokens tokens,
    required ColorScheme scheme,
    required String hintText,
    Widget? suffixIcon,
  }) {
    final radius = BorderRadius.circular(16);
    final fillColor =
        tokens.isDark ? const Color(0xFF14111B) : const Color(0xE6FFFFFF);
    final borderColor =
        tokens.isDark ? const Color(0x26FFFFFF) : tokens.glassBorder;
    final hintColor = tokens.isDark
        ? const Color(0xC2C9BDD0)
        : const Color(0xFF695B75);

    final normalBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: borderColor),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: scheme.error),
    );

    return InputDecoration(
      filled: true,
      fillColor: fillColor,
      hintText: hintText,
      hintStyle: TextStyle(fontSize: 14, color: hintColor),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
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

  Widget _buildAuthColumn(
    BuildContext context,
    AspiraThemeTokens tokens,
    ColorScheme scheme, {
    required bool compact,
  }) {
    final fieldGap = compact ? 14.0 : 16.0;
    final labelColor = tokens.textPrimary.withValues(alpha: 0.90);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: AspiraOrbLogo(size: compact ? 88 : 92),
          ),
          const SizedBox(height: 12),
          Text(
            'Selamat datang',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              height: 1.15,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                'Masuk untuk melapor dan memantau tindak lanjut warga bersama.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: tokens.textMuted,
                ),
              ),
            ),
          ),
          SizedBox(height: compact ? 22 : 24),
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: scheme.error.withValues(alpha: 0.35),
                ),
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
            const SizedBox(height: 16),
          ],
          _MinimalFieldLabel(label: 'Email', color: labelColor),
          const SizedBox(height: 7),
          TextFormField(
            controller: _emailController,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            style: TextStyle(fontSize: 14, color: tokens.textPrimary),
            decoration: _minimalInputDecoration(
              tokens: tokens,
              scheme: scheme,
              hintText: 'nama@email.com',
            ),
            validator: AuthValidators.validateEmail,
          ),
          SizedBox(height: fieldGap),
          _MinimalFieldLabel(label: 'Kata sandi', color: labelColor),
          const SizedBox(height: 7),
          TextFormField(
            controller: _passwordController,
            enabled: !_busy,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            style: TextStyle(fontSize: 14, color: tokens.textPrimary),
            decoration: _minimalInputDecoration(
              tokens: tokens,
              scheme: scheme,
              hintText: 'Masukkan kata sandi Anda',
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
                  size: 20,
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
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy ? null : _showForgotPasswordDialog,
              style: TextButton.styleFrom(
                foregroundColor: tokens.accent,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Lupa kata sandi?'),
            ),
          ),
          const SizedBox(height: 6),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: tokens.accent.withValues(
                    alpha: tokens.isDark ? 0.24 : 0.26,
                  ),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(54),
                backgroundColor: tokens.accent,
                foregroundColor: tokens.onAccent,
                elevation: 0,
                textStyle: const TextStyle(
                  fontSize: 15.5,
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
                        Icon(Icons.login_rounded, size: 19),
                        SizedBox(width: 8),
                        Text('Masuk'),
                      ],
                    ),
            ),
          ),
          SizedBox(height: compact ? 16 : 18),
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: tokens.isDark
                      ? const Color(0x1FFFFFFF)
                      : tokens.glassBorder,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'Atau lanjutkan dengan',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: tokens.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: tokens.isDark
                      ? const Color(0x1FFFFFFF)
                      : tokens.glassBorder,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 16 : 18),
          GoogleSignInButton(
            onPressed: _busy ? null : _signInWithGoogle,
            loading: _googleSubmitting,
            height: 52,
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => context.go(Routes.daftar),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: const StadiumBorder(),
              ),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 13.5),
                  children: [
                    TextSpan(
                      text: 'Belum punya akun? ',
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    TextSpan(
                      text: 'Daftar',
                      style: TextStyle(
                        color:
                            tokens.isDark ? tokens.textPrimary : tokens.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Warga dan Admin masuk lewat halaman ini dengan email atau Google.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: tokens.isDark
                  ? const Color(0x99E4DCE6)
                  : tokens.textMuted.withValues(alpha: 0.85),
            ),
          ),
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
    final topPad = topSafe + 24;
    final bottomPad = math.max(20.0, bottomSafe + 12);

    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, topPad, 24, bottomPad),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _buildAuthColumn(
                    context,
                    tokens,
                    scheme,
                    compact: true,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: topSafe + 8,
          right: 20,
          child: const _ThemeToggleButton(),
        ),
      ],
    );
  }

  Widget _buildWideLayout(
    BuildContext context,
    BoxConstraints constraints,
    AspiraThemeTokens tokens,
    ColorScheme scheme,
  ) {
    final topSafe = MediaQuery.paddingOf(context).top;
    final cardFill =
        tokens.isDark ? const Color(0xD614101B) : const Color(0xE8FBF8FD);

    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: cardFill,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: tokens.glassBorder),
                      boxShadow: [
                        BoxShadow(
                          color: (tokens.isDark
                                  ? Colors.black
                                  : const Color(0xFF2B1436))
                              .withValues(alpha: tokens.isDark ? 0.44 : 0.12),
                          blurRadius: 42,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 28, 32, 24),
                      child: _buildAuthColumn(
                        context,
                        tokens,
                        scheme,
                        compact: false,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: topSafe + 12,
          right: 20,
          child: const _ThemeToggleButton(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AspiraThemeTokens.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;
          return _LoginAmbientCanvas(
            isWide: isWide,
            child: isWide
                ? _buildWideLayout(context, constraints, tokens, scheme)
                : _buildCompactLayout(context, constraints, tokens, scheme),
          );
        },
      ),
    );
  }
}

class _LoginAmbientCanvas extends StatelessWidget {
  const _LoginAmbientCanvas({
    required this.isWide,
    required this.child,
  });

  final bool isWide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final isDark = tokens.isDark;

    final baseColors = isDark
        ? const [
            Color(0xFF150E1E),
            Color(0xFF0B0910),
            Color(0xFF07060A),
          ]
        : const [
            Color(0xFFECE1F2),
            Color(0xFFF6F1F9),
            Color(0xFFFAF7FC),
          ];

    final glowColor = isDark
        ? const Color(0xFF7B4A8B).withValues(alpha: 0.34)
        : const Color(0xFF9C66AE).withValues(alpha: 0.20);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: baseColors,
          stops: const [0.0, 0.42, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, isWide ? -0.58 : -0.68),
                  radius: 0.92,
                  colors: [
                    glowColor,
                    glowColor.withValues(alpha: glowColor.a * 0.36),
                    glowColor.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.50, 1.0],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _LoginDotGridPainter(
                accent: tokens.accent,
                isDark: isDark,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _LoginDotGridPainter extends CustomPainter {
  const _LoginDotGridPainter({
    required this.accent,
    required this.isDark,
  });

  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final maxHeight = size.height * 0.44;
    const spacing = 14.0;
    const dotRadius = 1.05;
    final maxAlpha = isDark ? 0.20 : 0.16;
    final paint = Paint()..style = PaintingStyle.fill;

    final halfW = size.width / 2;
    for (double y = spacing / 2; y <= maxHeight; y += spacing) {
      final verticalFade = math.pow(1.0 - (y / maxHeight), 1.5).toDouble();
      if (verticalFade <= 0.01) continue;

      for (double x = spacing / 2; x < size.width; x += spacing) {
        final nx = ((x - halfW).abs() / halfW).clamp(0.0, 1.0);
        final edgeFade = 1.0 - math.pow(nx, 2.6).toDouble() * 0.65;
        final alpha = maxAlpha * verticalFade * edgeFade;
        if (alpha <= 0.008) continue;

        paint.color = accent.withValues(alpha: alpha);
        canvas.drawCircle(Offset(x, y), dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LoginDotGridPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.isDark != isDark;
}

class _ThemeToggleButton extends ConsumerWidget {
  const _ThemeToggleButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AspiraThemeTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final fill = isDark ? const Color(0x991A1522) : const Color(0xCCFFFFFF);
    final borderColor =
        isDark ? const Color(0x2EFFFFFF) : tokens.glassBorder;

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
                size: 20,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MinimalFieldLabel extends StatelessWidget {
  const _MinimalFieldLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13,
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
              'Masukkan email terdaftar Anda. Buka tautan pemulihan dari email di perangkat ini untuk membuat kata sandi baru (cek folder Spam bila belum masuk).',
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
