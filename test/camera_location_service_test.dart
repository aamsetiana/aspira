// ============================================================================
// ASPIRA — Uji Unit EXIF Stripper, CameraService & LocationService (Issue #3)
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aspira/core/area_bounds.dart';
import 'package:aspira/core/errors.dart';
import 'package:aspira/services/camera_service.dart';
import 'package:aspira/services/jpeg_exif_stripper.dart';
import 'package:aspira/services/location_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

Uint8List _buildSegment(int marker, List<int> payload) {
  final length = payload.length + 2;
  return Uint8List.fromList([
    0xFF,
    marker,
    (length >> 8) & 0xFF,
    length & 0xFF,
    ...payload,
  ]);
}

Uint8List _buildSyntheticJpeg({
  bool includeExif = false,
  bool includeComment = false,
  bool includeIcc = false,
  bool includeNonIccApp2 = false,
  bool includeIptc = false,
  int scanPaddingBytes = 16,
}) {
  final builder = BytesBuilder(copy: false)
    ..add([0xFF, 0xD8]) // SOI
    ..add(_buildSegment(0xE0, [...ascii.encode('JFIF\x00'), 1, 1, 0, 0, 1, 0, 1, 0, 0])); // APP0

  if (includeExif) {
    builder.add(
      _buildSegment(0xE1, [
        ...ascii.encode('Exif\x00\x00'),
        ...ascii.encode('GPS_LAT_-6.9275_LNG_107.7215'),
      ]),
    );
  }
  if (includeIcc) {
    builder.add(
      _buildSegment(0xE2, [...ascii.encode('ICC_PROFILE\x00'), 1, 1, 0xAA, 0xBB]),
    );
  }
  if (includeNonIccApp2) {
    builder.add(_buildSegment(0xE2, ascii.encode('MPF\x00META')));
  }
  if (includeIptc) {
    builder.add(_buildSegment(0xED, ascii.encode('Photoshop 3.0 IPTC')));
  }
  if (includeComment) {
    builder.add(_buildSegment(0xFE, ascii.encode('Kamera HP')));
  }

  // SOS + entropy-coded data + EOI
  builder
    ..add(_buildSegment(0xDA, [0x01, 0x01, 0x00, 0x00, 0x3F, 0x00]))
    ..add(List<int>.filled(scanPaddingBytes, 0x42))
    ..add([0xFF, 0xD9]);

  return builder.toBytes();
}

Position _makePosition({
  double latitude = SimulationAreaBounds.centerLat,
  double longitude = SimulationAreaBounds.centerLng,
  double accuracy = 8.0,
}) {
  return Position(
    longitude: longitude,
    latitude: latitude,
    timestamp: DateTime(2026, 12, 28, 9, 0),
    accuracy: accuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

void main() {
  group('jpeg_exif_stripper', () {
    test('mendeteksi dan menghapus EXIF, IPTC, APP2 non-ICC, dan komentar sambil menjaga JFIF & ICC', () {
      final dirty = _buildSyntheticJpeg(
        includeExif: true,
        includeComment: true,
        includeIcc: true,
        includeNonIccApp2: true,
        includeIptc: true,
      );

      expect(isJpegBytes(dirty), isTrue);
      expect(hasExifOrMetadata(dirty), isTrue);

      final cleaned = stripJpegExif(dirty);
      expect(isJpegBytes(cleaned), isTrue);
      expect(hasExifOrMetadata(cleaned), isFalse);
      // Pastikan payload GPS & komentar benar-benar hilang.
      final cleanedLatin = latin1.decode(cleaned);
      expect(cleanedLatin, isNot(contains('GPS_LAT')));
      expect(cleanedLatin, isNot(contains('Kamera HP')));
      expect(cleanedLatin, isNot(contains('IPTC')));
      expect(cleanedLatin, isNot(contains('MPF')));
      // JFIF, ICC_PROFILE, dan EOI tetap terjaga.
      expect(cleanedLatin, contains('JFIF'));
      expect(cleanedLatin, contains('ICC_PROFILE'));
      expect(cleaned.sublist(cleaned.length - 2), [0xFF, 0xD9]);
    });

    test('menolak berkas non-JPEG dengan FormatException', () {
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);
      expect(isJpegBytes(pngBytes), isFalse);
      expect(hasExifOrMetadata(pngBytes), isFalse);
      expect(() => stripJpegExif(pngBytes), throwsFormatException);
    });
  });

  group('AspiraCameraService', () {
    test('mobile mendukung kamera langsung, kompresi bertahap <= 300 KB, dan hapus EXIF', () async {
      final largeDirty = _buildSyntheticJpeg(
        includeExif: true,
        includeComment: true,
        scanPaddingBytes: 420 * 1024,
      );
      final qualities = <int>[];
      ImageSource? capturedSource;

      final service = AspiraCameraService(
        isWeb: false,
        platform: TargetPlatform.android,
        checkCameraPermission: () async => PermissionStatus.granted,
        pickSingleImage: (source) async {
          capturedSource = source;
          return XFile.fromData(
            largeDirty,
            name: 'bukti.jpg',
            path: '/tmp/bukti.jpg',
          );
        },
        compressBytes: (
          bytes, {
          required minWidth,
          required minHeight,
          required quality,
        }) async {
          qualities.add(quality);
          // Simulasikan kompresi turun bertahap hingga < 300 KB pada kualitas kedua.
          final targetPadding = quality >= 82 ? 330 * 1024 : 210 * 1024;
          return _buildSyntheticJpeg(
            includeExif: true, // Sengaja tetap ada EXIF untuk menguji pertahanan lapis kedua.
            scanPaddingBytes: targetPadding,
          );
        },
      );

      expect(service.supportsDirectCamera, isTrue);
      final result = await service.takePhoto();
      final photo = result.when(
        success: (data) => data,
        failure: (err) => fail('Seharusnya sukses: $err'),
      );

      expect(capturedSource, ImageSource.camera);
      expect(qualities, [82, 68]);
      expect(photo, isNotNull);
      expect(photo!.exifStripped, isTrue);
      expect(photo.sizeBytes, lessThanOrEqualTo(PickedPhoto.targetMaxBytes));
      expect(hasExifOrMetadata(photo.bytes!), isFalse);
    });

    test('mengembalikan camera_permission_denied saat izin ditolak', () async {
      final service = AspiraCameraService(
        isWeb: false,
        platform: TargetPlatform.iOS,
        checkCameraPermission: () async => PermissionStatus.denied,
        requestCameraPermission: () async => PermissionStatus.denied,
      );

      final result = await service.takePhoto();
      final error = result.when(
        success: (_) => fail('Seharusnya gagal karena izin ditolak'),
        failure: (err) => err,
      );
      expect(error.kind, ErrorKind.forbidden);
      expect(error.code, 'camera_permission_denied');
    });

    test('mengembalikan camera_permission_permanently_denied dan bisa membuka pengaturan', () async {
      var opened = false;
      final service = AspiraCameraService(
        isWeb: false,
        platform: TargetPlatform.android,
        checkCameraPermission: () async => PermissionStatus.permanentlyDenied,
        openSettings: () async {
          opened = true;
          return true;
        },
      );

      final result = await service.takePhoto();
      final error = result.when(
        success: (_) => fail('Seharusnya gagal permanen'),
        failure: (err) => err,
      );
      expect(error.code, 'camera_permission_permanently_denied');
      expect(await service.openPermissionSettings(), isTrue);
      expect(opened, isTrue);
    });

    test('desktop/web otomatis memakai pemilih berkas dan membatasi maks. 3 foto', () async {
      ImageSource? usedSource;
      final sampleJpeg = _buildSyntheticJpeg(includeExif: true, scanPaddingBytes: 1024);

      final service = AspiraCameraService(
        isWeb: true,
        platform: TargetPlatform.linux,
        pickSingleImage: (source) async {
          usedSource = source;
          return null;
        },
        pickMultiImage: ({required limit}) async {
          return List.generate(
            4,
            (i) => XFile.fromData(sampleJpeg, name: 'foto-$i.jpg', path: '/tmp/foto-$i.jpg'),
          );
        },
        compressBytes: (
          bytes, {
          required minWidth,
          required minHeight,
          required quality,
        }) async => bytes,
      );

      expect(service.supportsDirectCamera, isFalse);
      final cancelResult = await service.takePhoto();
      expect(
        cancelResult.when(success: (d) => d, failure: (e) => fail('$e')),
        isNull,
      );
      expect(usedSource, ImageSource.gallery);

      final galleryResult = await service.pickFromGallery(maxCount: 5);
      final photos = galleryResult.when(
        success: (list) => list,
        failure: (e) => fail('$e'),
      );
      expect(photos, hasLength(3));
      expect(photos.every((p) => p.exifStripped && !hasExifOrMetadata(p.bytes!)), isTrue);
    });

    test('menolak non-JPEG pada Windows/Linux tanpa kompresi native', () async {
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      final service = AspiraCameraService(
        isWeb: false,
        platform: TargetPlatform.windows,
        pickSingleImage: (_) async => XFile.fromData(pngBytes, name: 'bukan.png', path: 'bukan.png'),
      );

      final result = await service.takePhoto();
      final error = result.when(
        success: (_) => fail('Seharusnya menolak PNG'),
        failure: (err) => err,
      );
      expect(error.kind, ErrorKind.validation);
      expect(error.code, 'unsupported_image_format');
    });

    test('menolak foto > 512 KiB setelah kompresi', () async {
      final huge = _buildSyntheticJpeg(scanPaddingBytes: 600 * 1024);
      final service = AspiraCameraService(
        isWeb: false,
        platform: TargetPlatform.linux,
        pickSingleImage: (_) async => XFile.fromData(huge, name: 'besar.jpg', path: 'besar.jpg'),
      );

      final result = await service.takePhoto();
      final error = result.when(
        success: (_) => fail('Seharusnya menolak foto > 512 KiB'),
        failure: (err) => err,
      );
      expect(error.kind, ErrorKind.validation);
      expect(error.code, 'photo_too_large');
    });
  });

  group('AspiraLocationService', () {
    test('mengembalikan koordinat akurat dan menandai akurasi rendah (> 50 m) tanpa memblokir', () async {
      final accurate = AspiraLocationService(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: ({required timeout}) async => _makePosition(accuracy: 10),
      );
      final okPoint = (await accurate.getCurrentLocation()).when(
        success: (p) => p,
        failure: (e) => fail('$e'),
      );
      expect(okPoint.isLowAccuracy, isFalse);
      expect(okPoint.isInsideServiceArea, isTrue);

      final fuzzy = AspiraLocationService(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.always,
        getCurrentPosition: ({required timeout}) async => _makePosition(accuracy: 75),
      );
      final fuzzyPoint = (await fuzzy.getCurrentLocation()).when(
        success: (p) => p,
        failure: (e) => fail('$e'),
      );
      expect(fuzzyPoint.isLowAccuracy, isTrue);
      expect(fuzzyPoint.accuracyMeters, 75);
    });

    test('menangani GPS mati, izin ditolak, dan izin ditolak permanen', () async {
      var openedLocSettings = false;
      var openedAppSettings = false;

      final disabled = AspiraLocationService(
        isLocationServiceEnabled: () async => false,
        openLocationSettingsFn: () async {
          openedLocSettings = true;
          return true;
        },
        openAppSettingsFn: () async {
          openedAppSettings = true;
          return true;
        },
      );
      expect(
        (await disabled.getCurrentLocation()).when(
          success: (_) => fail('Seharusnya gagal'),
          failure: (e) => e.code,
        ),
        'location_service_disabled',
      );
      expect(await disabled.openLocationSettings(), isTrue);
      expect(await disabled.openAppPermissionSettings(), isTrue);
      expect(openedLocSettings && openedAppSettings, isTrue);

      final denied = AspiraLocationService(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.denied,
        requestPermission: () async => LocationPermission.denied,
      );
      expect(
        (await denied.getCurrentLocation()).when(
          success: (_) => fail('Seharusnya gagal'),
          failure: (e) => e.code,
        ),
        'location_permission_denied',
      );

      final deniedForever = AspiraLocationService(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.deniedForever,
      );
      expect(
        (await deniedForever.getCurrentLocation()).when(
          success: (_) => fail('Seharusnya gagal'),
          failure: (e) => e.code,
        ),
        'location_permission_permanently_denied',
      );
    });

    test('jatuh ke posisi terakhir saat timeout, atau gagal timeout bila cache kosong', () async {
      final withFallback = AspiraLocationService(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: ({required timeout}) async => throw TimeoutException('lama'),
        getLastKnownPosition: () async => _makePosition(accuracy: 25),
      );
      final cached = (await withFallback.getCurrentLocation()).when(
        success: (p) => p,
        failure: (e) => fail('$e'),
      );
      expect(cached.accuracyMeters, 25);

      final noFallback = AspiraLocationService(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: ({required timeout}) async => throw TimeoutException('lama'),
        getLastKnownPosition: () async => null,
      );
      final err = (await noFallback.getCurrentLocation()).when(
        success: (_) => fail('Seharusnya timeout'),
        failure: (e) => e,
      );
      expect(err.kind, ErrorKind.timeout);
      expect(err.code, 'location_timeout');
    });

    test('watchPosition memancarkan koordinat real-time berurutan tanpa batas kotak simulasi', () async {
      final controller = StreamController<Position>();
      final service = AspiraLocationService(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: ({required timeout}) async => _makePosition(
          latitude: -6.2088,
          longitude: 106.8456,
          accuracy: 6,
        ),
        getPositionStream: () => controller.stream,
      );

      final received = <LocationPoint>[];
      final sub = service.watchPosition().listen(received.add);
      addTearDown(() async {
        await controller.close();
        await sub.cancel();
      });

      await pumpEventQueue();
      expect(received, hasLength(1));
      expect(received.first.latitude, closeTo(-6.2088, 0.0001));
      expect(received.first.longitude, closeTo(106.8456, 0.0001));
      expect(received.first.isInsideServiceArea, isTrue);

      controller.add(
        _makePosition(latitude: -6.2095, longitude: 106.8462, accuracy: 4),
      );
      controller.add(
        _makePosition(latitude: -6.2102, longitude: 106.8470, accuracy: 5),
      );
      await pumpEventQueue();

      expect(received, hasLength(3));
      expect(received.last.latitude, closeTo(-6.2102, 0.0001));
      expect(received.last.longitude, closeTo(106.8470, 0.0001));
    });
  });
}
