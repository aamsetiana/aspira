// ============================================================================
// ASPIRA — Layar Peta Laporan (Pemilik: @lesmanafadel, Issue #9)
// ----------------------------------------------------------------------------
// Catatan UX: saat pin lokasi A/B diketuk, kamera peta TIDAK melompat otomatis;
// cukup perbarui kartu ringkas laporan di bawah/samping.
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';

class PetaPage extends StatelessWidget {
  const PetaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peta Laporan')),
      body: const EmptyStateView(
        icon: Icons.map_outlined,
        title: 'Peta Interaktif flutter_map (Issue #9)',
        message: 'Akan diimplementasikan oleh @lesmanafadel. Wajib tampilkan atribusi peta.',
      ),
    );
  }
}
