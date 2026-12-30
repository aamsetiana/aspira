// ============================================================================
// ASPIRA — Validasi Koordinat Lokasi Real-Time (mirror aspira_area_bounds)
// ----------------------------------------------------------------------------
// Sumber kebenaran tetap di database: 0006_allow_realtime_gps_location.sql
// Menerima seluruh koordinat GPS bumi WGS-84 yang sah (-90..90, -180..180).
// Nilai `centerLat`/`centerLng` hanya menjadi fallback awal sebelum sinyal GPS
// pertama diterima dan tidak pernah mengunci posisi pengguna.
// ============================================================================

abstract final class SimulationAreaBounds {
  static const double minLat = -90.0;
  static const double maxLat = 90.0;
  static const double minLng = -180.0;
  static const double maxLng = 180.0;

  static const double centerLat = -6.9275;
  static const double centerLng = 107.7225;
}

/// Mengembalikan `true` jika koordinat merupakan titik GPS bumi WGS-84 yang sah.
bool isInsideSimulationArea(double latitude, double longitude) {
  if (!latitude.isFinite || !longitude.isFinite) return false;
  return latitude >= SimulationAreaBounds.minLat &&
      latitude <= SimulationAreaBounds.maxLat &&
      longitude >= SimulationAreaBounds.minLng &&
      longitude <= SimulationAreaBounds.maxLng;
}
