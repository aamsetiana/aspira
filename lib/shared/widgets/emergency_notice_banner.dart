// ============================================================================
// ASPIRA — Peringatan tenang "Bukan untuk darurat · Hubungi 112"
// ----------------------------------------------------------------------------
// Wajib tampil di Beranda dan Formulir Lapor (RANCANGAN §7.1, §18).
// ============================================================================

import 'package:material_ui/material_ui.dart';

class EmergencyNoticeBanner extends StatelessWidget {
  const EmergencyNoticeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bukan untuk keadaan darurat · Hubungi 112 jika mendesak.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
