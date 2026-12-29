// ============================================================================
// ASPIRA — Latar Mesh Aurora & Kartu Kaca Terpadu (Cerah ↔ Gelap Mulus)
// ----------------------------------------------------------------------------
// Seluruh layar memakai gradien GPU 4 lapis identik di Mode Cerah maupun Gelap
// sehingga siluet aurora (plum kiri-atas, hangat kanan-atas, kabut kiri-bawah)
// selalu terlihat dan terinterpolasi mulus frame-by-frame tanpa kedipan.
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Latar mesh aurora GPU terpadu untuk Mode Cerah (**Pearl Mauve Glass**)
/// maupun Mode Gelap (**Obsidian Plum Glass**).
class AspiraAmbientBackdrop extends StatelessWidget {
  const AspiraAmbientBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.backgroundTop,
            tokens.background,
            tokens.backgroundBottom,
          ],
          stops: const [0.0, 0.48, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.72, -0.78),
                  radius: 1.05,
                  colors: [
                    tokens.glowPlum,
                    tokens.glowPlum.withValues(alpha: tokens.glowPlum.a * 0.42),
                    tokens.glowPlum.withValues(alpha: 0),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.88, -0.34),
                  radius: 0.92,
                  colors: [
                    tokens.glowWarm,
                    tokens.glowWarm.withValues(alpha: tokens.glowWarm.a * 0.40),
                    tokens.glowWarm.withValues(alpha: 0),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.78, 0.82),
                  radius: 0.95,
                  colors: [
                    tokens.glowMist,
                    tokens.glowMist.withValues(alpha: tokens.glowMist.a * 0.35),
                    tokens.glowMist.withValues(alpha: 0),
                  ],
                  stops: const [0.0, 0.50, 1.0],
                ),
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
