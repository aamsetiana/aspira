// ============================================================================
// ASPIRA — Layanan Geocoding (implementasi: @Ers8, Issue #12)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.2, §3.3, §17
//
// Strategi berlapis:
// 1. Android/iOS/macOS: SDK `geocoding` native (locale id_ID).
// 2. Web/Windows/Linux (serta cadangan saat SDK native gagal/kosong):
//    Edge Function Supabase `reverse-geocode`.
// 3. Alamat bersifat nullable: kegagalan geocoding tidak boleh membuat aplikasi
//    crash atau menghalangi pengiriman laporan.
// ============================================================================

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';

import '../core/supabase.dart';

typedef ReverseGeocodeLookup = Future<String?> Function({
  required double latitude,
  required double longitude,
});

abstract interface class GeocodingService {
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  });
}

/// Memvalidasi rentang koordinat bumi yang sah.
bool isValidCoordinates(double latitude, double longitude) {
  if (!latitude.isFinite || !longitude.isFinite) return false;
  return latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
}

/// SDK `geocoding` hanya mendukung Android, iOS, dan macOS (bukan Web).
bool supportsNativeGeocodingPlatform({
  required bool isWeb,
  required TargetPlatform platform,
}) {
  if (isWeb) return false;
  return platform == TargetPlatform.android ||
      platform == TargetPlatform.iOS ||
      platform == TargetPlatform.macOS;
}

/// Menyusun alamat singkat berbahasa Indonesia dari [Placemark] native.
String? formatPlacemarkAddress(Placemark place) {
  final street = place.street?.trim();
  final thoroughfare = [
    place.thoroughfare?.trim(),
    place.subThoroughfare?.trim(),
  ].whereType<String>().where((p) => p.isNotEmpty).join(' ');

  final line1 = (street != null && street.isNotEmpty) ? street : thoroughfare;
  final candidates = <String?>[
    line1,
    place.subLocality?.trim(),
    place.locality?.trim(),
    place.subAdministrativeArea?.trim(),
  ];

  final unique = <String>[];
  final seen = <String>{};
  for (final raw in candidates) {
    if (raw == null || raw.isEmpty) continue;
    final key = raw.toLowerCase();
    if (seen.add(key)) {
      unique.add(raw);
    }
  }

  if (unique.isNotEmpty) {
    return unique.join(', ');
  }

  for (final fallback in <String?>[
    place.name?.trim(),
    place.administrativeArea?.trim(),
  ]) {
    if (fallback != null && fallback.isNotEmpty) {
      return fallback;
    }
  }
  return null;
}

/// Mengekstrak nilai `address` dari respons Edge Function `reverse-geocode`.
String? extractAddressFromFunctionResponse(Object? data) {
  if (data is! Map) return null;
  final value = data['address'];
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? _normalizeAddress(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}

Future<String?> _defaultNativeLookup({
  required double latitude,
  required double longitude,
}) async {
  // Instance dibuat di dalam closure agar tidak pernah dijalankan di
  // Web/Windows/Linux (di mana platform factory native tidak tersedia).
  final geocoding = Geocoding(locale: const Locale('id', 'ID'));
  final placemarks = await geocoding.placemarkFromCoordinates(
    latitude,
    longitude,
    locale: const Locale('id', 'ID'),
  );
  if (placemarks.isEmpty) return null;
  return formatPlacemarkAddress(placemarks.first);
}

Future<String?> _defaultEdgeFunctionLookup({
  required double latitude,
  required double longitude,
}) async {
  if (!isSupabaseConfigured) return null;
  final response = await supabase.functions.invoke(
    'reverse-geocode',
    body: {
      'latitude': latitude,
      'longitude': longitude,
    },
  );
  if (response.status < 200 || response.status >= 300) return null;
  return extractAddressFromFunctionResponse(response.data);
}

class AspiraGeocodingService implements GeocodingService {
  AspiraGeocodingService({
    ReverseGeocodeLookup? nativeLookup,
    ReverseGeocodeLookup? edgeFunctionLookup,
    bool? useNative,
    this.timeout = const Duration(seconds: 6),
  })  : _nativeLookup = nativeLookup ?? _defaultNativeLookup,
        _edgeFunctionLookup = edgeFunctionLookup ?? _defaultEdgeFunctionLookup,
        _useNative = useNative ??
            supportsNativeGeocodingPlatform(
              isWeb: kIsWeb,
              platform: defaultTargetPlatform,
            );

  final ReverseGeocodeLookup _nativeLookup;
  final ReverseGeocodeLookup _edgeFunctionLookup;
  final bool _useNative;
  final Duration timeout;

  @override
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    if (!isValidCoordinates(latitude, longitude)) return null;

    if (_useNative) {
      final nativeResult = await _safeInvoke(
        _nativeLookup,
        latitude: latitude,
        longitude: longitude,
      );
      if (nativeResult != null) return nativeResult;
    }

    return _safeInvoke(
      _edgeFunctionLookup,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<String?> _safeInvoke(
    ReverseGeocodeLookup lookup, {
    required double latitude,
    required double longitude,
  }) async {
    try {
      final result = await lookup(
        latitude: latitude,
        longitude: longitude,
      ).timeout(timeout);
      return _normalizeAddress(result);
    } catch (_) {
      return null;
    }
  }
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

final geocodingServiceProvider = Provider<GeocodingService>((ref) {
  if (kDemoMode) return StubGeocodingService();
  return AspiraGeocodingService();
});
