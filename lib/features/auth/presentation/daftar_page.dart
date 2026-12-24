// ============================================================================
// ASPIRA — Layar Daftar Akun (Pemilik: @aamsetiana, Issue #2)
// ============================================================================

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../shared/widgets/widgets.dart';

class DaftarPage extends StatelessWidget {
  const DaftarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go(Routes.masuk),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: const Text('Daftar Akun'),
      ),
      body: EmptyStateView(
        icon: Icons.person_add_alt_1_rounded,
        title: 'Formulir Daftar Akun (Issue #2)',
        message: 'Akan diimplementasikan oleh @aamsetiana. Akun baru otomatis berperan Warga.',
        action: OutlinedButton(
          onPressed: () => context.go(Routes.masuk),
          child: const Text('Kembali ke Masuk'),
        ),
      ),
    );
  }
}
