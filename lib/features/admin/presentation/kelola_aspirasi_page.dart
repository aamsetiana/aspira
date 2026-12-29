// ============================================================================
// ASPIRA — Kelola Aspirasi Admin (Pemilik: @lesmanafadel, Issue #11)
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';

class KelolaAspirasiPage extends StatelessWidget {
  const KelolaAspirasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Kelola Aspirasi')),
      body: const AspiraAmbientBackdrop(
        child: SafeArea(
          child: EmptyStateView(
            icon: Icons.forum_outlined,
            title: 'Kelola Aspirasi Admin (Issue #11)',
            message: 'Akan diimplementasikan oleh @lesmanafadel.',
          ),
        ),
      ),
    );
  }
}
