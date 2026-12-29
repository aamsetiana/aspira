// ============================================================================
// ASPIRA — Kelola Laporan Admin (Pemilik: @lesmanafadel, Issue #10)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/enums.dart';
import '../../../shared/widgets/widgets.dart';
import '../../reports/data/report_repository.dart';
import 'widgets/ubah_status_dialog.dart';

class KelolaLaporanPage extends ConsumerWidget {
  const KelolaLaporanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(reportsListProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Kelola Laporan')),
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          child: reportsAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(message: 'Gagal memuat laporan: $e'),
            data: (reports) => ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: reports.length,
              itemBuilder: (context, i) {
                final r = reports[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AspiraGlassCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      title: Text('${r.kode ?? r.id} · ${r.kategori.label}'),
                      subtitle: Text(
                        '${r.pelaporDisamarkan ?? 'Warga'} · ${r.alamat ?? '-'}',
                      ),
                      trailing: StatusBadge(status: r.status),
                      onTap: () => showUbahStatusDialog(context, report: r),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
