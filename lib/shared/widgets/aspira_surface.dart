// ============================================================================
// ASPIRA — Latar Ambient & Kartu Kaca Terpadu (Cerah ↔ Gelap Mulus)
// ----------------------------------------------------------------------------
// Seluruh layar memakai lapisan pohon widget yang sama agar transisi
// ThemeMode melakukan crossfade warna & cahaya ambient tanpa kedipan.
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Latar ambient bercahaya lembut yang sama di Mode Cerah maupun Gelap.
/// Tekstur latar gelap di-crossfade lewat [AspiraThemeTokens.darkBlend].
class AspiraAmbientBackdrop extends StatelessWidget {
  const AspiraAmbientBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final imageOpacity = (tokens.darkBlend * 0.85).clamp(0.0, 1.0);

    return ColoredBox(
      color: tokens.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -150,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  width: 460,
                  height: 460,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        tokens.glowPlum,
                        tokens.glowPlum.withValues(alpha: tokens.glowPlum.a * 0.35),
                        tokens.glowPlum.withValues(alpha: 0),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 80,
            left: -170,
            child: IgnorePointer(
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      tokens.glowMist,
                      tokens.glowMist.withValues(alpha: tokens.glowMist.a * 0.32),
                      tokens.glowMist.withValues(alpha: 0),
                    ],
                    stops: const [0.0, 0.58, 1.0],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            right: -90,
            child: IgnorePointer(
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      tokens.glowWarm,
                      tokens.glowWarm.withValues(alpha: tokens.glowWarm.a * 0.32),
                      tokens.glowWarm.withValues(alpha: 0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Opacity(
              opacity: imageOpacity,
              child: const Image(
                image: AssetImage('assets/images/warga_bg_dark.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Kartu kaca dengan bayangan ambient lembut & permukaan [Material] agar ink
/// splash [ListTile] selalu tampil tanpa assertion.
class AspiraGlassCard extends StatelessWidget {
  const AspiraGlassCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.roseTint = false,
    this.strong = false,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool roseTint;
  final bool strong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final fill = roseTint
        ? tokens.glassRose
        : strong
            ? tokens.glassStrong
            : tokens.glass;
    final radius = BorderRadius.circular(borderRadius);
    final side = BorderSide(
      color: roseTint
          ? tokens.accent.withValues(alpha: tokens.isDark ? 0.34 : 0.28)
          : tokens.glassBorder,
    );
    final body = Padding(padding: padding, child: child);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: tokens.cardShadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(borderRadius: radius, side: side),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? body
            : InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: body,
              ),
      ),
    );
  }
}
