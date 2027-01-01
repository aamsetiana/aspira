import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Logo horizontal mengikuti warna latar, termasuk foto gelap di halaman masuk.
class AspiraLogo extends StatelessWidget {
  const AspiraLogo({required this.width, this.onDarkPhoto = false, super.key});

  final double width;
  final bool onDarkPhoto;

  @override
  Widget build(BuildContext context) {
    final dark = onDarkPhoto || AspiraThemeTokens.of(context).isDark;
    return Image.asset(
      dark
          ? 'assets/images/aspira-gelap.png'
          : 'assets/images/aspira-cerah.png',
      width: width,
      height: width * 200 / 776,
      fit: BoxFit.contain,
      semanticLabel: 'ASPIRA',
      gaplessPlayback: true,
    );
  }
}

/// Membangun path vektor eksak simbol ASPIRA (huruf **A** + potongan balon
/// percakapan) dari `desain/aset/logo-aspira/aspira-simbol-plum.svg` dengan
/// aturan isi [PathFillType.evenOdd] dan skala mempertahankan rasio `800 / 736`.
Path buildAspiraSymbolPath(Rect bounds) {
  final raw = Path()
    ..fillType = PathFillType.evenOdd
    // Huruf A luar
    ..moveTo(400, 0)
    ..cubicTo(474, 0, 516, 25, 546, 94)
    ..lineTo(794, 664)
    ..cubicTo(810, 701, 786, 736, 746, 736)
    ..lineTo(630, 736)
    ..cubicTo(603, 736, 586, 725, 575, 699)
    ..lineTo(539, 615)
    ..quadraticBezierTo(534, 603, 521, 603)
    ..lineTo(279, 603)
    ..quadraticBezierTo(266, 603, 261, 615)
    ..lineTo(225, 699)
    ..cubicTo(214, 725, 197, 736, 170, 736)
    ..lineTo(54, 736)
    ..cubicTo(14, 736, -10, 701, 6, 664)
    ..lineTo(254, 94)
    ..cubicTo(284, 25, 326, 0, 400, 0)
    ..close()
    // Potongan balon percakapan tengah (`S515 480 441 480` -> `C575 420 515 480 441 480`)
    ..moveTo(359, 212)
    ..lineTo(441, 212)
    ..cubicTo(515, 212, 575, 272, 575, 346)
    ..cubicTo(575, 420, 515, 480, 441, 480)
    ..lineTo(359, 480)
    ..cubicTo(341, 480, 328, 483, 312, 491)
    ..lineTo(198, 548)
    ..cubicTo(188, 553, 181, 546, 187, 535)
    ..lineTo(239, 443)
    ..cubicTo(245, 432, 245, 426, 240, 416)
    ..cubicTo(230, 396, 225, 373, 225, 346)
    ..cubicTo(225, 272, 285, 212, 359, 212)
    ..close();

  const srcW = 800.0;
  const srcH = 736.0;
  final scale = math.min(bounds.width / srcW, bounds.height / srcH);
  final dx = bounds.left + (bounds.width - srcW * scale) / 2;
  final dy = bounds.top + (bounds.height - srcH * scale) / 2;

  final matrix = Float64List.fromList([
    scale, 0, 0, 0,
    0, scale, 0, 0,
    0, 0, 1, 0,
    dx, dy, 0, 1,
  ]);
  return raw.transform(matrix);
}

/// Emblem orb kaca bercahaya ASPIRA dengan simbol vektor tajam di pusatnya.
///
/// Memakai animasi masuk satu kali (`TweenAnimationBuilder`) yang menghormati
/// preferensi `disableAnimations` dan selalu selesai bersih tanpa loop.
class AspiraOrbLogo extends StatelessWidget {
  const AspiraOrbLogo({
    this.size = 92,
    this.showRings = true,
    super.key,
  });

  final double size;
  final bool showRings;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final stageWidth = showRings ? size * 2.1 : size;
    final stageHeight = showRings ? size * 1.44 : size;

    return Semantics(
      label: 'ASPIRA',
      image: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.94, end: 1.0),
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) => Transform.scale(
          scale: scale,
          child: child,
        ),
        child: SizedBox(
          width: stageWidth,
          height: stageHeight,
          child: CustomPaint(
            painter: _AspiraOrbPainter(
              orbDiameter: size,
              isDark: tokens.isDark,
              accent: tokens.accent,
              showRings: showRings,
            ),
          ),
        ),
      ),
    );
  }
}

class _AspiraOrbPainter extends CustomPainter {
  const _AspiraOrbPainter({
    required this.orbDiameter,
    required this.isDark,
    required this.accent,
    required this.showRings,
  });

  final double orbDiameter;
  final bool isDark;
  final Color accent;
  final bool showRings;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = orbDiameter / 2;
    final orbRect = Rect.fromCircle(center: center, radius: r);

    // 1. Cincin orbital tipis konsentris dengan gradasi vertikal transparan.
    if (showRings) {
      final innerRingR = r * 1.34;
      final outerRingR = r * 1.76;

      final innerRingRect = Rect.fromCircle(center: center, radius: innerRingR);
      final innerRingPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: isDark ? 0.16 : 0.20),
            accent.withValues(alpha: isDark ? 0.06 : 0.08),
            accent.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(innerRingRect);
      canvas.drawCircle(center, innerRingR, innerRingPaint);

      final outerRingRect = Rect.fromCircle(center: center, radius: outerRingR);
      final outerRingPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: isDark ? 0.08 : 0.11),
            accent.withValues(alpha: isDark ? 0.03 : 0.04),
            accent.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(outerRingRect);
      canvas.drawCircle(center, outerRingR, outerRingPaint);
    }

    // 2. Aura pendaran lembut di belakang orb.
    final auraR = r * 1.52;
    final auraRect = Rect.fromCircle(center: center, radius: auraR);
    final auraColor = isDark
        ? const Color(0xFF9E64AF)
        : const Color(0xFF8C53A0);
    canvas.drawCircle(
      center,
      auraR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            auraColor.withValues(alpha: isDark ? 0.34 : 0.24),
            auraColor.withValues(alpha: isDark ? 0.12 : 0.08),
            auraColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.54, 1.0],
        ).createShader(auraRect),
    );

    // 3. Bayangan kedalaman di bawah orb.
    canvas.drawCircle(
      center + Offset(0, r * 0.14),
      r * 0.94,
      Paint()
        ..color = (isDark ? Colors.black : const Color(0xFF2B1436)).withValues(
          alpha: isDark ? 0.58 : 0.28,
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.34),
    );

    // 4. Isi bola kaca-obsidian (di-clip ke lingkaran r).
    final orbClip = Path()..addOval(orbRect);
    canvas.save();
    canvas.clipPath(orbClip);

    final sphereColors = isDark
        ? const [
            Color(0xFF140B1D),
            Color(0xFF241333),
            Color(0xFF633C76),
            Color(0xFFECD2EE),
          ]
        : const [
            Color(0xFF21102D),
            Color(0xFF3D1F4F),
            Color(0xFF7C4F8F),
            Color(0xFFF4E1F6),
          ];

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.0, 0.08),
          radius: 0.98,
          colors: sphereColors,
          stops: const [0.0, 0.56, 0.85, 1.0],
        ).createShader(orbRect),
    );

    // Dua guratan cahaya organik samar di dalam bola.
    final wispBlur = MaskFilter.blur(BlurStyle.normal, r * 0.22);
    final wisp1 = Path()
      ..moveTo(center.dx - r * 0.72, center.dy - r * 0.18)
      ..quadraticBezierTo(
        center.dx - r * 0.18,
        center.dy - r * 0.62,
        center.dx + r * 0.42,
        center.dy - r * 0.24,
      )
      ..quadraticBezierTo(
        center.dx + r * 0.02,
        center.dy - r * 0.10,
        center.dx - r * 0.56,
        center.dy + r * 0.22,
      )
      ..close();
    canvas.drawPath(
      wisp1,
      Paint()
        ..color = const Color(0xFFB87ECB).withValues(alpha: isDark ? 0.34 : 0.38)
        ..maskFilter = wispBlur,
    );

    final wisp2 = Path()
      ..moveTo(center.dx - r * 0.36, center.dy + r * 0.56)
      ..quadraticBezierTo(
        center.dx + r * 0.22,
        center.dy + r * 0.34,
        center.dx + r * 0.72,
        center.dy - r * 0.08,
      )
      ..quadraticBezierTo(
        center.dx + r * 0.58,
        center.dy + r * 0.58,
        center.dx - r * 0.08,
        center.dy + r * 0.78,
      )
      ..close();
    canvas.drawPath(
      wisp2,
      Paint()
        ..color = const Color(0xFFE7BDEE).withValues(alpha: isDark ? 0.28 : 0.32)
        ..maskFilter = wispBlur,
    );

    // Kilau kaca atas halus.
    final topGlossRect = Rect.fromCenter(
      center: Offset(center.dx - r * 0.16, center.dy - r * 0.52),
      width: r * 1.15,
      height: r * 0.62,
    );
    canvas.drawOval(
      topGlossRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF9EEFB).withValues(alpha: isDark ? 0.30 : 0.36),
            const Color(0xFFE8CEF0).withValues(alpha: 0.0),
          ],
          stops: const [0.0, 1.0],
        ).createShader(topGlossRect),
    );

    // Rim cahaya Fresnel bagian dalam.
    final innerRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0)
      ..shader = const SweepGradient(
        colors: [
          Color(0x55E2B7EA),
          Color(0xD6F7E2FB),
          Color(0x459F68B2),
          Color(0xCCEED0F2),
          Color(0x55E2B7EA),
        ],
        stops: [0.0, 0.22, 0.50, 0.78, 1.0],
      ).createShader(orbRect);
    canvas.drawCircle(center, r - 1.8, innerRimPaint);

    canvas.restore();

    // 5. Garis tepi spekular 1.25px di keliling luar r.
    final outerRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = const SweepGradient(
        transform: GradientRotation(-math.pi * 0.75),
        colors: [
          Color(0xFAFFFFFF),
          Color(0xA6E8C2EF),
          Color(0x3D9F68B2),
          Color(0xD6F3DBF7),
          Color(0xFAFFFFFF),
        ],
        stops: [0.0, 0.24, 0.52, 0.80, 1.0],
      ).createShader(orbRect);
    canvas.drawCircle(center, r, outerRimPaint);

    // 6. Simbol vektor ASPIRA di pusat orb (sedikit naik untuk keseimbangan optis).
    final symW = orbDiameter * 0.44;
    final symH = symW * (736 / 800);
    final symBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy - orbDiameter * 0.015),
      width: symW,
      height: symH,
    );
    final symPath = buildAspiraSymbolPath(symBounds);

    canvas.drawPath(
      symPath,
      Paint()
        ..color = const Color(0x6AF2D9F7)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, orbDiameter * 0.06),
    );
    canvas.drawPath(
      symPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFF1DDF5)],
        ).createShader(symBounds),
    );
  }

  @override
  bool shouldRepaint(covariant _AspiraOrbPainter oldDelegate) =>
      oldDelegate.orbDiameter != orbDiameter ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent ||
      oldDelegate.showRings != showRings;
}
