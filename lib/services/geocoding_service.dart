// ============================================================================
// ASPIRA — Kontrak GeocodingService (implementasi asli: @Ers8, Issue #12)
// ----------------------------------------------------------------------------
// Android/iOS/macOS: SDK geocoding | Web/Windows/Linux: Edge Function.
// Alamat bersifat nullable: gagal geocoding tidak boleh membuat aplikasi crash.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class GeocodingService {
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  });
}

class StubGeocodingService implements GeocodingService {
  @override
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    return 'Jl. Merdeka 12, Desa Cantilan';
  }
}

final geocodingServiceProvider = Provider<GeocodingService>(
  (ref) => StubGeocodingService(),
);
