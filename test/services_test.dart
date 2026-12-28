// ============================================================================
// ASPIRA — Uji Unit Layanan Platform (Issue #12)
// ============================================================================

import 'dart:async';

import 'package:aspira/services/connectivity_service.dart';
import 'package:aspira/services/geocoding_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';

void main() {
  group('Geocoding helpers', () {
    test('isValidCoordinates memvalidasi rentang lintang/bujur dan NaN', () {
      expect(isValidCoordinates(-6.9275, 107.7215), isTrue);
      expect(isValidCoordinates(90, -180), isTrue);
      expect(isValidCoordinates(-91, 107.7215), isFalse);
      expect(isValidCoordinates(-6.9275, 181), isFalse);
      expect(isValidCoordinates(double.nan, 107.7215), isFalse);
      expect(isValidCoordinates(-6.9275, double.infinity), isFalse);
    });

    test('supportsNativeGeocodingPlatform hanya aktif di Android/iOS/macOS non-web', () {
      expect(
        supportsNativeGeocodingPlatform(
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        isTrue,
      );
      expect(
        supportsNativeGeocodingPlatform(
          isWeb: false,
          platform: TargetPlatform.iOS,
        ),
        isTrue,
      );
      expect(
        supportsNativeGeocodingPlatform(
          isWeb: false,
          platform: TargetPlatform.macOS,
        ),
        isTrue,
      );
      expect(
        supportsNativeGeocodingPlatform(
          isWeb: true,
          platform: TargetPlatform.android,
        ),
        isFalse,
      );
      expect(
        supportsNativeGeocodingPlatform(
          isWeb: false,
          platform: TargetPlatform.windows,
        ),
        isFalse,
      );
      expect(
        supportsNativeGeocodingPlatform(
          isWeb: false,
          platform: TargetPlatform.linux,
        ),
        isFalse,
      );
    });

    test('formatPlacemarkAddress menyusun alamat singkat tanpa duplikat', () {
      const place = Placemark(
        street: 'Jl. Merdeka 12',
        subLocality: 'Desa Cantilan',
        locality: 'desa cantilan',
        subAdministrativeArea: 'Kab. Bandung',
      );
      expect(
        formatPlacemarkAddress(place),
        'Jl. Merdeka 12, Desa Cantilan, Kab. Bandung',
      );
    });

    test('formatPlacemarkAddress memakai fallback name lalu mengembalikan null bila kosong', () {
      const fallback = Placemark(name: 'Balai Desa Cantilan');
      expect(formatPlacemarkAddress(fallback), 'Balai Desa Cantilan');

      const empty = Placemark(street: '   ', locality: '');
      expect(formatPlacemarkAddress(empty), isNull);
    });

    test('extractAddressFromFunctionResponse memvalidasi bentuk data', () {
      expect(
        extractAddressFromFunctionResponse({'address': ' Jl. Merdeka 12 '}),
        'Jl. Merdeka 12',
      );
      expect(extractAddressFromFunctionResponse({'address': '   '}), isNull);
      expect(extractAddressFromFunctionResponse({'address': null}), isNull);
      expect(extractAddressFromFunctionResponse({'address': 123}), isNull);
      expect(extractAddressFromFunctionResponse('bukan map'), isNull);
      expect(extractAddressFromFunctionResponse(null), isNull);
    });
  });

  group('AspiraGeocodingService', () {
    test('mengembalikan null untuk koordinat tidak valid tanpa memanggil provider', () async {
      var called = false;
      final service = AspiraGeocodingService(
        useNative: true,
        nativeLookup: ({required latitude, required longitude}) async {
          called = true;
          return 'Tidak boleh dipanggil';
        },
        edgeFunctionLookup: ({required latitude, required longitude}) async {
          called = true;
          return 'Tidak boleh dipanggil';
        },
      );

      final result = await service.reverseGeocode(
        latitude: 120,
        longitude: 107.7,
      );
      expect(result, isNull);
      expect(called, isFalse);
    });

    test('memakai hasil native terlebih dahulu bila tersedia', () async {
      var edgeCalled = false;
      final service = AspiraGeocodingService(
        useNative: true,
        nativeLookup: ({required latitude, required longitude}) async {
          return '  Jl. Merdeka 12, Desa Cantilan  ';
        },
        edgeFunctionLookup: ({required latitude, required longitude}) async {
          edgeCalled = true;
          return 'Cadangan';
        },
      );

      final result = await service.reverseGeocode(
        latitude: -6.9275,
        longitude: 107.7215,
      );
      expect(result, 'Jl. Merdeka 12, Desa Cantilan');
      expect(edgeCalled, isFalse);
    });

    test('jatuh ke Edge Function bila native gagal atau kosong', () async {
      final service = AspiraGeocodingService(
        useNative: true,
        nativeLookup: ({required latitude, required longitude}) async {
          throw Exception('native error');
        },
        edgeFunctionLookup: ({required latitude, required longitude}) async {
          return 'Jl. Balai Desa 3';
        },
      );

      final result = await service.reverseGeocode(
        latitude: -6.9275,
        longitude: 107.7215,
      );
      expect(result, 'Jl. Balai Desa 3');
    });

    test('melewati native pada platform Web/Windows/Linux', () async {
      var nativeCalled = false;
      final service = AspiraGeocodingService(
        useNative: false,
        nativeLookup: ({required latitude, required longitude}) async {
          nativeCalled = true;
          return 'Native';
        },
        edgeFunctionLookup: ({required latitude, required longitude}) async {
          return 'Alamat Edge Function';
        },
      );

      final result = await service.reverseGeocode(
        latitude: -6.9275,
        longitude: 107.7215,
      );
      expect(result, 'Alamat Edge Function');
      expect(nativeCalled, isFalse);
    });

    test('mengembalikan null bila timeout atau semua sumber gagal', () async {
      final service = AspiraGeocodingService(
        useNative: false,
        timeout: const Duration(milliseconds: 20),
        edgeFunctionLookup: ({required latitude, required longitude}) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return 'Terlambat';
        },
      );

      final result = await service.reverseGeocode(
        latitude: -6.9275,
        longitude: 107.7215,
      );
      expect(result, isNull);
    });
  });

  group('ConnectivityService', () {
    test('hasActiveConnectivity memetakan seluruh kombinasi utama', () {
      expect(hasActiveConnectivity(const []), isFalse);
      expect(
        hasActiveConnectivity(const [ConnectivityResult.none]),
        isFalse,
      );
      expect(
        hasActiveConnectivity(const [ConnectivityResult.wifi]),
        isTrue,
      );
      expect(
        hasActiveConnectivity(const [
          ConnectivityResult.wifi,
          ConnectivityResult.mobile,
        ]),
        isTrue,
      );
      expect(
        hasActiveConnectivity(const [ConnectivityResult.ethernet]),
        isTrue,
      );
    });

    test('isOnline mengembalikan false saat none dan true saat wifi', () async {
      final offline = PlatformConnectivityService(
        checkConnectivity: () async => const [ConnectivityResult.none],
      );
      expect(await offline.isOnline, isFalse);

      final online = PlatformConnectivityService(
        checkConnectivity: () async => const [ConnectivityResult.wifi],
      );
      expect(await online.isOnline, isTrue);
    });

    test('isOnline tidak melempar exception bila pengecekan radio gagal', () async {
      final service = PlatformConnectivityService(
        checkConnectivity: () async => throw Exception('channel error'),
      );
      expect(await service.isOnline, isTrue);
    });

    test('watchOnline menyaring status duplikat berurutan', () async {
      final controller = StreamController<List<ConnectivityResult>>();
      addTearDown(controller.close);

      final service = PlatformConnectivityService(
        onConnectivityChanged: () => controller.stream,
      );

      final emitted = <bool>[];
      final sub = service.watchOnline().listen(emitted.add);
      addTearDown(sub.cancel);

      controller.add(const [ConnectivityResult.wifi]);
      controller.add(const [ConnectivityResult.mobile]); // tetap online
      controller.add(const [ConnectivityResult.none]);
      controller.add(const [ConnectivityResult.none]); // tetap offline
      controller.add(const [ConnectivityResult.ethernet]);

      await Future<void>.delayed(Duration.zero);
      expect(emitted, [true, false, true]);
    });
  });
}
