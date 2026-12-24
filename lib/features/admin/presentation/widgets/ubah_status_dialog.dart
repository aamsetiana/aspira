// ============================================================================
// ASPIRA — Kontrak Modal Ubah Status Laporan (Pemilik: @aamsetiana, Issue #5)
// ----------------------------------------------------------------------------
// Dipanggil dari Kelola Laporan Admin (desktop maupun mobile).
// Implementasi final Issue #5 menegakkan: wajib alasan saat Ditolak dan
// wajib minimal 1 foto hasil saat Selesai.
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';

Future<void> showUbahStatusDialog(
  BuildContext context, {
  required Report report,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Ubah Status ${report.kode ?? report.id}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(status: report.status),
          const SizedBox(height: 12),
          Text(
            report.status.isFinal
                ? 'Status Selesai bersifat final dan tidak dapat diubah lagi.'
                : 'Modal transaksi ubah status + foto hasil akan diselesaikan pada Issue #5 (@aamsetiana).',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
