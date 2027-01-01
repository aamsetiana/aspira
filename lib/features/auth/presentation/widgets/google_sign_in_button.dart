// ============================================================================
// ASPIRA — Tombol "Lanjutkan dengan Google" + Logo G Vektor 4 Warna
// ----------------------------------------------------------------------------
// Gaya pil kaca buram selaras FigCraft, area sentuh minimal 48 dp.
// ============================================================================

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';

/// Lambang "G" 4 warna resmi Google yang digambar secara vektor tajam.
class GoogleLogoMark extends StatelessWidget {
  const GoogleLogoMark({this.size = 20, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.38;
    final strokeWidth = size.width * 0.20;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    // Merah (atas)
    canvas.drawArc(rect, -0.83 * math.pi, 0.61 * math.pi, false, arcPaint(const Color(0xFFEA4335)));
    // Kuning (kiri)
    canvas.drawArc(rect, 0.78 * math.pi, 0.39 * math.pi, false, arcPaint(const Color(0xFFFBBC05)));
    // Hijau (bawah)
    canvas.drawArc(rect, 0.20 * math.pi, 0.58 * math.pi, false, arcPaint(const Color(0xFF34A853)));
    // Biru (kanan)
    final bluePaint = arcPaint(const Color(0xFF4285F4));
    canvas.drawArc(rect, -0.03 * math.pi, 0.24 * math.pi, false, bluePaint);

    // Palang horizontal tengah biru
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius + strokeWidth * 0.32, center.dy),
      bluePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tombol pil kaca buram untuk masuk atau mendaftar melalui akun Google.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    required this.onPressed,
    this.loading = false,
    this.label = 'Lanjutkan dengan Google',
    this.height = 52,
    super.key,
  });

  final VoidCallback? onPressed;
  final bool loading;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final bgColor =
        tokens.isDark ? const Color(0xFF14111B) : tokens.glassStrong;
    final borderColor =
        tokens.isDark ? const Color(0x28FFFFFF) : tokens.glassBorder;

    return OutlinedButton(
      onPressed: loading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        minimumSize: Size.fromHeight(height),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        backgroundColor: bgColor,
        foregroundColor: tokens.textPrimary,
        side: BorderSide(color: borderColor),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: loading
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.accent,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const GoogleLogoMark(size: 20),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );
  }
}
