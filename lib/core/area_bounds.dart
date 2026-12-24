// ============================================================================
// ASPIRA — Batas wilayah simulasi (mirror sisi klien dari aspira_area_bounds)
// ----------------------------------------------------------------------------
// Sumber kebenaran tetap di database: supabase/migrations/0001_initial_schema.sql
// Validasi ini hanya memberi umpan balik cepat di UI/peta sebelum dikirim.
// ============================================================================

abstract final class SimulationAreaBounds {
  static const double minLat = -6.9400;
  static const double maxLat = -6.9150;
  static const double minLng = 107.7100;
  static const double maxLng = 107.7350;

  static const double centerLat = (minLat + maxLat) / 2;
  static const double centerLng = (minLng + maxLng) / 2;
}

/// Mengembalikan `true` jika koordinat berada di dalam kotak batas simulasi.
bool isInsideSimulationArea(double latitude, double longitude) {
  return latitude >= SimulationAreaBounds.minLat &&
      latitude <= SimulationAreaBounds.maxLat &&
      longitude >= SimulationAreaBounds.minLng &&
      longitude <= SimulationAreaBounds.maxLng;
}
