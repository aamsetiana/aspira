// ============================================================================
// ASPIRA — Layanan Lokasi GPS Real-Time (implementasi: @aamsetiana, Issue #3)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.2, §3.3, §6.2
//
// Menangani layanan GPS nonaktif, penolakan izin (sementara/permanen),
// timeout dengan cadangan posisi terakhir, penanda akurasi rendah (> 50 m),
// serta pelacakan posisi real-time via `watchPosition()` tanpa mengunci ke
// koordinat simulasi.
// ============================================================================

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../core/area_bounds.dart';
import '../core/errors.dart';
import '../core/result.dart';
import '../core/supabase.dart';

typedef ServiceEnabledFn = Future<bool> Function();
typedef LocationPermissionFn = Future<LocationPermission> Function();
typedef CurrentPositionFn = Future<Position> Function({
  required Duration timeout,
});
typedef LastKnownPositionFn = Future<Position?> Function();
typedef PositionStreamFn = Stream<Position> Function();
typedef OpenLocationSettingsFn = Future<bool> Function();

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

  bool get isInsideServiceArea => isInsideSimulationArea(latitude, longitude);
}

abstract interface class LocationService {
  Future<Result<LocationPoint>> getCurrentLocation();
  Stream<LocationPoint> watchPosition();
  Future<bool> openLocationSettings();
  Future<bool> openAppPermissionSettings();
}

class AspiraLocationService implements LocationService {
  AspiraLocationService({
    ServiceEnabledFn? isLocationServiceEnabled,
    LocationPermissionFn? checkPermission,
    LocationPermissionFn? requestPermission,
    CurrentPositionFn? getCurrentPosition,
    LastKnownPositionFn? getLastKnownPosition,
    PositionStreamFn? getPositionStream,
    OpenLocationSettingsFn? openLocationSettingsFn,
    OpenLocationSettingsFn? openAppSettingsFn,
    this.timeout = const Duration(seconds: 12),
  })  : _isLocationServiceEnabled =
            isLocationServiceEnabled ?? Geolocator.isLocationServiceEnabled,
        _checkPermission = checkPermission ?? Geolocator.checkPermission,
        _requestPermission = requestPermission ?? Geolocator.requestPermission,
        _getCurrentPosition = getCurrentPosition ?? _defaultGetCurrentPosition,
        _getLastKnownPosition =
            getLastKnownPosition ?? _defaultGetLastKnownPosition,
        _getPositionStream = getPositionStream ?? _defaultGetPositionStream,
        _openLocationSettingsFn =
            openLocationSettingsFn ?? Geolocator.openLocationSettings,
        _openAppSettingsFn = openAppSettingsFn ?? Geolocator.openAppSettings;

  final ServiceEnabledFn _isLocationServiceEnabled;
  final LocationPermissionFn _checkPermission;
  final LocationPermissionFn _requestPermission;
  final CurrentPositionFn _getCurrentPosition;
  final LastKnownPositionFn _getLastKnownPosition;
  final PositionStreamFn _getPositionStream;
  final OpenLocationSettingsFn _openLocationSettingsFn;
  final OpenLocationSettingsFn _openAppSettingsFn;
  final Duration timeout;

  static Future<Position> _defaultGetCurrentPosition({
    required Duration timeout,
  }) {
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: timeout,
      ),
    );
  }

  static Future<Position?> _defaultGetLastKnownPosition() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      // Web dan sebagian platform desktop tidak mendukung getLastKnownPosition.
      return null;
    }
  }

  static Stream<Position> _defaultGetPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    );
  }

  static const AppError _serviceDisabledError = AppError(
    kind: ErrorKind.forbidden,
    code: 'location_service_disabled',
    message:
        'Layanan lokasi (GPS) belum aktif. Aktifkan GPS di pengaturan perangkat atau geser pin secara manual di peta.',
  );

  static const AppError _permissionDeniedError = AppError(
    kind: ErrorKind.forbidden,
    code: 'location_permission_denied',
    message:
        'Izin lokasi diperlukan untuk menandai titik kerusakan. Anda dapat mengizinkan akses lokasi atau menggeser pin secara manual.',
  );

  static const AppError _permissionPermanentlyDeniedError = AppError(
    kind: ErrorKind.forbidden,
    code: 'location_permission_permanently_denied',
    message:
        'Izin lokasi ditolak permanen. Buka Pengaturan untuk mengaktifkannya, atau geser pin secara manual di peta.',
  );

  static const AppError _locationUnavailableError = AppError(
    kind: ErrorKind.forbidden,
    code: 'location_unavailable',
    message:
        'GPS tidak tersedia di perangkat ini. Silakan geser pin secara manual di peta.',
  );

  static const AppError _timeoutError = AppError(
    kind: ErrorKind.timeout,
    code: 'location_timeout',
    message:
        'Sinyal GPS terlalu lama ditemukan. Coba lagi di area terbuka atau geser pin secara manual.',
  );

  LocationPoint _toPoint(Position position) {
    return LocationPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
    );
  }

  Future<AppError?> _ensureReady() async {
    final enabled = await _isLocationServiceEnabled();
    if (!enabled) return _serviceDisabledError;

    var permission = await _checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await _requestPermission();
    }

    switch (permission) {
      case LocationPermission.denied:
        return _permissionDeniedError;
      case LocationPermission.deniedForever:
        return _permissionPermanentlyDeniedError;
      case LocationPermission.unableToDetermine:
        return _locationUnavailableError;
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        return null;
    }
  }

  @override
  Future<Result<LocationPoint>> getCurrentLocation() async {
    try {
      final readyError = await _ensureReady();
      if (readyError != null) return Failure(readyError);

      final position = await _getCurrentPosition(timeout: timeout);
      return Success(_toPoint(position));
    } on TimeoutException {
      try {
        final fallback = await _getLastKnownPosition();
        if (fallback != null) {
          return Success(_toPoint(fallback));
        }
      } catch (_) {
        // Abaikan kegagalan cache posisi; kembalikan pesan timeout.
      }
      return const Failure(_timeoutError);
    } on LocationServiceDisabledException {
      return const Failure(_serviceDisabledError);
    } on PermissionDeniedException {
      return const Failure(_permissionDeniedError);
    } on UnsupportedError {
      return const Failure(_locationUnavailableError);
    } on MissingPluginException {
      return const Failure(_locationUnavailableError);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Stream<LocationPoint> watchPosition() async* {
    try {
      final readyError = await _ensureReady();
      if (readyError != null) return;
    } catch (_) {
      return;
    }

    try {
      final initial = await _getCurrentPosition(timeout: timeout);
      yield _toPoint(initial);
    } catch (_) {
      try {
        final cached = await _getLastKnownPosition();
        if (cached != null) yield _toPoint(cached);
      } catch (_) {
        // Lanjut ke stream posisi bila cache tidak tersedia.
      }
    }

    try {
      await for (final position in _getPositionStream()) {
        yield _toPoint(position);
      }
    } catch (_) {
      // Hentikan stream secara aman bila platform tidak mendukung pembaruan GPS.
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    try {
      return await _openLocationSettingsFn();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openAppPermissionSettings() async {
    try {
      return await _openAppSettingsFn();
    } catch (_) {
      return false;
    }
  }
}

class StubLocationService implements LocationService {
  static const _point = LocationPoint(
    latitude: SimulationAreaBounds.centerLat,
    longitude: SimulationAreaBounds.centerLng,
    accuracyMeters: 8,
  );

  @override
  Future<Result<LocationPoint>> getCurrentLocation() async {
    return const Success(_point);
  }

  @override
  Stream<LocationPoint> watchPosition() => Stream.value(_point);

  @override
  Future<bool> openLocationSettings() async => false;

  @override
  Future<bool> openAppPermissionSettings() async => false;
}

final locationServiceProvider = Provider<LocationService>((ref) {
  if (kDemoMode) return StubLocationService();
  return AspiraLocationService();
});
