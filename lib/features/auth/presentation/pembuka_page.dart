// ============================================================================
// ASPIRA — Layar Pembuka (Pemilik: @aamsetiana, Issue #2)
// ----------------------------------------------------------------------------
// Ditampilkan saat sesi sedang dipulihkan agar layar tidak berkedip ke /masuk.
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/widgets.dart';

class PembukaPage extends StatefulWidget {
  const PembukaPage({super.key});

  @override
  State<PembukaPage> createState() => _PembukaPageState();
}

class _PembukaPageState extends State<PembukaPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _fade = curved;
    _scale = Tween<double>(begin: 0.90, end: 1.0).animate(curved);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AspiraLogo(width: 194),
                      const SizedBox(height: 14),
                      Text(
                        'Lapor Warga dan Aspirasi',
                        style: TextStyle(
                          fontSize: 16,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: tokens.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
