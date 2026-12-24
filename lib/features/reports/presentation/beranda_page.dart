// ============================================================================
// ASPIRA — Layar Beranda Warga (Pemilik: @BadotBae, Issue #6)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/report_repository.dart';

class BerandaPage extends ConsumerWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(reportsListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      body: reportsAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat laporan: $e',
          onRetry: () => ref.invalidate(reportsListProvider),
        ),
        data: (reports) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const EmergencyNoticeBanner(),
            const SizedBox(height: 16),
            Text(
              'Laporan terbaru di sekitar (${reports.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            for (final report in reports)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(report.kategori.label),
                  subtitle: Text(
                    report.alamat ?? report.deskripsi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: StatusBadge(status: report.status),
                  onTap: () => context.go(Routes.detailLaporan(report.id)),
                ),
              ),
            const SizedBox(height: 8),
            const Text(
              'Kerangka halaman Beranda (Issue #6 — @BadotBae).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
