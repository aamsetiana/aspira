// ============================================================================
// ASPIRA — Laporan Saya / Riwayat (Pemilik: @BadotBae, Issue #7)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/report_repository.dart';

class LaporanSayaPage extends ConsumerWidget {
  const LaporanSayaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mineAsync = ref.watch(myReportsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Saya')),
      body: mineAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat riwayat: $e',
          onRetry: () => ref.invalidate(myReportsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyStateView(
              title: 'Belum ada laporan',
              message: 'Laporan yang Anda kirim akan muncul di sini.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final r = items[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text('${r.kode ?? r.id} · ${r.kategori.label}'),
                  subtitle: Text(r.alamat ?? r.deskripsi, maxLines: 1),
                  trailing: StatusBadge(status: r.status),
                  onTap: () => context.go(Routes.detailLaporan(r.id)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
