// ============================================================================
// ASPIRA — Dasbor Admin (Pemilik: @lesmanafadel, Issue #11)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/enums.dart';
import '../../../shared/widgets/widgets.dart';
import '../../reports/data/report_repository.dart';

class DasborAdminPage extends ConsumerWidget {
  const DasborAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(reportsListProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Dasbor Admin')),
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          child: reportsAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(message: 'Gagal memuat dasbor: $e'),
            data: (reports) {
              final pending =
                  reports.where((r) => r.status == ReportStatus.menunggu).length;
              return EmptyStateView(
                icon: Icons.dashboard_outlined,
                title: 'Dasbor Admin (Issue #11 — @lesmanafadel)',
                message:
                    'Total laporan demo: ${reports.length} · Menunggu: $pending',
              );
            },
          ),
        ),
      ),
    );
  }
}
