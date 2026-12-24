// ============================================================================
// ASPIRA — Kontrak LocationService (implementasi asli: @aamsetiana, Issue #3)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.2, §3.3, §6.2
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/area_bounds.dart';
import '../core/result.dart';

class LocationPoint {
  const LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;

  bool get isLowAccuracy => accuracyMeters > 50;
}

abstract interface class LocationService {
  Future<Result<LocationPoint>> getCurrentLocation();
}

class StubLocationService implements LocationService {
  @override
  Future<Result<LocationPoint>> getCurrentLocation() async {
    return const Success(
      LocationPoint(
        latitude: SimulationAreaBounds.centerLat,
        longitude: SimulationAreaBounds.centerLng,
        accuracyMeters: 8,
      ),
    );
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => StubLocationService(),
);
