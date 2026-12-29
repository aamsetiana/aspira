// ============================================================================
// ASPIRA — Formulir Buat Laporan 5 Langkah (Pemilik: @aamsetiana, Issue #4)
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../../core/area_bounds.dart';
import '../../../shared/widgets/widgets.dart';
import 'widgets/location_picker_map.dart';

class LaporPage extends StatefulWidget {
  const LaporPage({super.key});

  @override
  State<LaporPage> createState() => _LaporPageState();
}

class _LaporPageState extends State<LaporPage> {
  double _lat = SimulationAreaBounds.centerLat;
  double _lng = SimulationAreaBounds.centerLng;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Buat Laporan')),
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
            children: [
              const EmergencyNoticeBanner(),
              const SizedBox(height: 16),
              AspiraGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Formulir 5 Langkah (Issue #4 — @aamsetiana)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Langkah: Kategori → Foto (maks. 3) → Lokasi + deteksi 50 m → Deskripsi → Kirim.',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    LocationPickerMap(
                      initialLatitude: _lat,
                      initialLongitude: _lng,
                      onChanged: (lat, lng) => setState(() {
                        _lat = lat;
                        _lng = lng;
                      }),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Koordinat terpilih: ${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
