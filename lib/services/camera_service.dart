// ============================================================================
// ASPIRA — Layanan Kamera & Pemilih Foto (implementasi: @aamsetiana, Issue #3)
// ----------------------------------------------------------------------------
// Wajib: maks. 3 foto, kompresi ke ~300 KB, dan HAPUS metadata EXIF/GPS
// (RANCANGAN.md §3.2, §6.2, §9.3, §10.2).
// Mobile (Android/iOS): kamera langsung | Desktop/Web: pemilih berkas.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart'
    show CompressFormat, FlutterImageCompress;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/errors.dart';
import '../core/result.dart';
import '../core/supabase.dart';
import 'jpeg_exif_stripper.dart';

typedef CameraPermissionFn = Future<PermissionStatus> Function();
typedef OpenSettingsFn = Future<bool> Function();
typedef PickSingleImageFn = Future<XFile?> Function(ImageSource source);
typedef PickMultiImageFn = Future<List<XFile>> Function({required int limit});
typedef CompressImageBytesFn = Future<Uint8List> Function(
  Uint8List bytes, {
  required int minWidth,
  required int minHeight,
  required int quality,
});

class PickedPhoto {
  const PickedPhoto({
    required this.localPath,
    required this.sizeBytes,
    required this.exifStripped,
    this.bytes,
    this.fileName,
  });

  static const int maxPhotoCount = 3;
  static const int targetMaxBytes = 300 * 1024;
  static const int hardMaxBytes = 512 * 1024;

  final String localPath;
  final int sizeBytes;
  final bool exifStripped;
  final Uint8List? bytes;
  final String? fileName;
}

/// True hanya pada platform mobile native yang mendukung kamera langsung.
bool supportsDirectCameraPlatform({
  required bool isWeb,
  required TargetPlatform platform,
}) {
  if (isWeb) return false;
  return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
}

/// True pada platform yang didukung `flutter_image_compress` (Web/mobile/macOS).
bool supportsNativeCompressPlatform({
  required bool isWeb,
  required TargetPlatform platform,
}) {
  if (isWeb) return true;
  return platform == TargetPlatform.android ||
      platform == TargetPlatform.iOS ||
      platform == TargetPlatform.macOS;
}

abstract interface class CameraService {
  bool get supportsDirectCamera;
  Future<Result<PickedPhoto?>> takePhoto();
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3});
  Future<bool> openPermissionSettings();
}

class AspiraCameraService implements CameraService {
  AspiraCameraService({
    this._checkCameraPermission,
    this._requestCameraPermission,
    this._openSettings,
    PickSingleImageFn? pickSingleImage,
    PickMultiImageFn? pickMultiImage,
    CompressImageBytesFn? compressBytes,
    bool? isWeb,
    TargetPlatform? platform,
  })  : _isWeb = isWeb ?? kIsWeb,
        _platform = platform ?? defaultTargetPlatform,
        _pickSingleImage = pickSingleImage ?? _defaultPickSingle,
        _pickMultiImage = pickMultiImage ?? _defaultPickMulti,
        _compressBytes = compressBytes ?? _defaultCompressBytes;

  static const List<(int, int)> _compressionLadder = <(int, int)>[
    (1600, 82),
    (1280, 68),
    (1024, 54),
    (800, 40),
  ];

  final bool _isWeb;
  final TargetPlatform _platform;
  final CameraPermissionFn? _checkCameraPermission;
  final CameraPermissionFn? _requestCameraPermission;
  final OpenSettingsFn? _openSettings;
  final PickSingleImageFn _pickSingleImage;
  final PickMultiImageFn _pickMultiImage;
  final CompressImageBytesFn _compressBytes;

  bool get _useNativeCompress => supportsNativeCompressPlatform(
        isWeb: _isWeb,
        platform: _platform,
      );

  @override
  bool get supportsDirectCamera => supportsDirectCameraPlatform(
        isWeb: _isWeb,
        platform: _platform,
      );

  static Future<XFile?> _defaultPickSingle(ImageSource source) {
    return ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      requestFullMetadata: false,
    );
  }

  static Future<List<XFile>> _defaultPickMulti({required int limit}) {
    return ImagePicker().pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      limit: limit,
      requestFullMetadata: false,
    );
  }

  static Future<Uint8List> _defaultCompressBytes(
    Uint8List bytes, {
    required int minWidth,
    required int minHeight,
    required int quality,
  }) {
    return FlutterImageCompress.compressWithList(
      bytes,
      minWidth: minWidth,
      minHeight: minHeight,
      quality: quality,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
  }

  Future<PermissionStatus> _checkPermission() async {
    if (!supportsDirectCamera) return PermissionStatus.granted;
    final fn = _checkCameraPermission;
    if (fn != null) return fn();
    return Permission.camera.status;
  }

  Future<PermissionStatus> _requestPermission() async {
    final fn = _requestCameraPermission;
    if (fn != null) return fn();
    return Permission.camera.request();
  }

  @override
  Future<bool> openPermissionSettings() async {
    try {
      final fn = _openSettings;
      if (fn != null) return await fn();
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Result<PickedPhoto?>> takePhoto() async {
    try {
      if (supportsDirectCamera) {
        var status = await _checkPermission();
        if (status.isDenied) {
          status = await _requestPermission();
        }
        if (status.isPermanentlyDenied || status.isRestricted) {
          return const Failure(
            AppError(
              kind: ErrorKind.forbidden,
              code: 'camera_permission_permanently_denied',
              message:
                  'Izin kamera ditolak permanen. Buka Pengaturan perangkat untuk mengaktifkan kamera, atau pilih foto dari berkas.',
            ),
          );
        }
        if (!status.isGranted && !status.isLimited) {
          return const Failure(
            AppError(
              kind: ErrorKind.forbidden,
              code: 'camera_permission_denied',
              message:
                  'Izin kamera diperlukan untuk memotret kondisi di lapangan. Aktifkan izin di Pengaturan atau pilih foto dari berkas.',
            ),
          );
        }
      }

      final source =
          supportsDirectCamera ? ImageSource.camera : ImageSource.gallery;
      final file = await _pickSingleImage(source);
      if (file == null) return const Success(null);

      final processed = await _processImage(file);
      return switch (processed) {
        Success(:final data) => Success<PickedPhoto?>(data),
        Failure(:final error) => Failure<PickedPhoto?>(error),
      };
    } on PlatformException catch (error) {
      if (error.code.toLowerCase().contains('permission') ||
          error.code.toLowerCase().contains('access_denied')) {
        return Failure(
          AppError(
            kind: ErrorKind.forbidden,
            code: 'camera_permission_denied',
            message:
                'Izin kamera diperlukan untuk memotret kondisi di lapangan. Aktifkan izin di Pengaturan atau pilih foto dari berkas.',
            cause: error,
          ),
        );
      }
      return Failure(mapError(error));
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3}) async {
    final effectiveMax = maxCount.clamp(1, PickedPhoto.maxPhotoCount);
    try {
      final List<XFile> files;
      if (effectiveMax == 1) {
        final single = await _pickSingleImage(ImageSource.gallery);
        files = single == null ? const [] : <XFile>[single];
      } else {
        final picked = await _pickMultiImage(limit: effectiveMax);
        files = picked.take(effectiveMax).toList();
      }

      final results = <PickedPhoto>[];
      for (final file in files) {
        final processed = await _processImage(file);
        final failure = processed.when(
          success: (photo) {
            results.add(photo);
            return null;
          },
          failure: (error) => error,
        );
        if (failure != null) {
          return Failure(failure);
        }
      }
      return Success(results);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  Future<Result<PickedPhoto>> _processImage(XFile file) async {
    final raw = await file.readAsBytes();
    if (raw.isEmpty) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: 'empty_photo',
          message: 'Berkas foto kosong atau tidak dapat dibaca.',
        ),
      );
    }

    var working = raw;
    if (_useNativeCompress) {
      for (final (dimension, quality) in _compressionLadder) {
        try {
          final compressed = await _compressBytes(
            working,
            minWidth: dimension,
            minHeight: dimension,
            quality: quality,
          );
          if (compressed.isEmpty) break;
          final shrank = compressed.length < working.length;
          // Pada input non-JPEG (mis. PNG), hasil kompresi pertama mengonversi ke JPEG.
          if (shrank || !isJpegBytes(working)) {
            working = compressed;
          }
          if (working.length <= PickedPhoto.targetMaxBytes &&
              isJpegBytes(working)) {
            break;
          }
          if (!shrank && isJpegBytes(working)) {
            break;
          }
        } on MissingPluginException {
          break;
        } on UnsupportedError {
          break;
        }
      }
    }

    if (!isJpegBytes(working)) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: 'unsupported_image_format',
          message:
              'Format foto harus JPEG (.jpg/.jpeg) agar bebas metadata EXIF.',
        ),
      );
    }

    try {
      working = stripJpegExif(working);
    } on FormatException catch (error) {
      return Failure(
        AppError(
          kind: ErrorKind.validation,
          code: 'invalid_jpeg',
          message: 'Berkas foto JPEG rusak atau tidak dapat diproses.',
          cause: error,
        ),
      );
    }

    if (hasExifOrMetadata(working)) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: 'exif_strip_failed',
          message: 'Metadata EXIF gagal dihapus dari foto. Pilih foto lain.',
        ),
      );
    }

    if (working.length > PickedPhoto.hardMaxBytes) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: 'photo_too_large',
          message:
              'Ukuran foto masih melebihi batas 500 KB setelah dikompresi. Pilih foto lain.',
        ),
      );
    }

    return Success(
      PickedPhoto(
        localPath: file.path,
        sizeBytes: working.length,
        exifStripped: true,
        bytes: working,
        fileName: file.name,
      ),
    );
  }
}

class StubCameraService implements CameraService {
  @override
  bool get supportsDirectCamera => false;

  @override
  Future<Result<PickedPhoto?>> takePhoto() async {
    return const Failure(
      AppError(
        kind: ErrorKind.unknown,
        message: 'Layanan kamera dinonaktifkan pada mode demo.',
      ),
    );
  }

  @override
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3}) async {
    return const Success([]);
  }

  @override
  Future<bool> openPermissionSettings() async => false;
}

final cameraServiceProvider = Provider<CameraService>((ref) {
  if (kDemoMode) return StubCameraService();
  return AspiraCameraService();
});
