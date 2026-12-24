// ============================================================================
// ASPIRA — Halaman Aspirasi Warga (Pemilik: @BadotBae, Issue #8)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/enums.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/aspiration_repository.dart';

class AspirasiPage extends ConsumerWidget {
  const AspirasiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listAsync = ref.watch(aspirationsListProvider(AspirationSort.terbaru));
    return Scaffold(
      appBar: AppBar(title: const Text('Aspirasi Warga')),
      body: listAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat aspirasi: $e',
          onRetry: () =>
              ref.invalidate(aspirationsListProvider(AspirationSort.terbaru)),
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final item in items)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(item.judul),
                  subtitle: Text('${item.jumlahDukungan} dukungan'),
                  trailing: AspirationStatusBadge(status: item.status),
                ),
              ),
            const SizedBox(height: 8),
            const Text(
              'Kerangka halaman Aspirasi (Issue #8 — @BadotBae).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
