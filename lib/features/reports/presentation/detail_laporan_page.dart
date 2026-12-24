// ============================================================================
// ASPIRA — Detail Laporan & Garis Waktu (Pemilik: @BadotBae, Issue #7)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/enums.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/report_repository.dart';

class DetailLaporanPage extends ConsumerWidget {
  const DetailLaporanPage({required this.reportId, super.key});

  final String reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(reportDetailProvider(reportId));
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Laporan')),
      body: detailAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat detail laporan: $e',
          onRetry: () => ref.invalidate(reportDetailProvider(reportId)),
        ),
        data: (report) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                StatusBadge(status: report.status),
                const SizedBox(width: 8),
                Text(report.kode ?? report.id),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              report.kategori.label,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(report.deskripsi),
            const SizedBox(height: 16),
            const Text(
              'Riwayat Status',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            for (final entry in report.riwayatStatus)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: StatusBadge(status: entry.status),
                subtitle: Text(entry.catatan ?? 'Diperbarui oleh sistem'),
              ),
            const SizedBox(height: 12),
            const Text(
              'Kerangka halaman Detail Laporan (Issue #7 — @BadotBae).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
