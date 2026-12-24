// ============================================================================
// ASPIRA — Kontrak Komponen Mini-Map Pemilih Lokasi (Pemilik: @lesmanafadel, #9)
// ----------------------------------------------------------------------------
// Dipakai ulang oleh Formulir Lapor Langkah 3 (lib/features/reports/presentation/lapor_page.dart).
// ============================================================================

import 'package:material_ui/material_ui.dart';

class LocationPickerMap extends StatelessWidget {
  const LocationPickerMap({
    required this.initialLatitude,
    required this.initialLongitude,
    required this.onChanged,
    super.key,
  });

  final double initialLatitude;
  final double initialLongitude;
  final void Function(double latitude, double longitude) onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on_rounded, size: 32, color: scheme.primary),
              const SizedBox(height: 6),
              const Text(
                'Mini-map geser pin (Issue #9 — @lesmanafadel)',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '${initialLatitude.toStringAsFixed(5)}, ${initialLongitude.toStringAsFixed(5)}',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
