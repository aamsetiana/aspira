// ============================================================================
// ASPIRA — Kontrak CameraService (implementasi asli: @aamsetiana, Issue #3)
// ----------------------------------------------------------------------------
// Wajib: kompresi ke ~300 KB dan HAPUS metadata EXIF (RANCANGAN §9.3, §10.2).
// Mobile: kamera langsung | Desktop/Web: pemilih berkas.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors.dart';
import '../core/result.dart';

class PickedPhoto {
  const PickedPhoto({
    required this.localPath,
    required this.sizeBytes,
    required this.exifStripped,
  });

  final String localPath;
  final int sizeBytes;
  final bool exifStripped;
}

abstract interface class CameraService {
  Future<Result<PickedPhoto?>> takePhoto();
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3});
}

class StubCameraService implements CameraService {
  @override
  Future<Result<PickedPhoto?>> takePhoto() async {
    return const Failure(
      AppError(
        kind: ErrorKind.unknown,
        message: 'Layanan kamera akan disambungkan pada Issue #3.',
      ),
    );
  }

  @override
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3}) async {
    return const Success([]);
  }
}

final cameraServiceProvider = Provider<CameraService>(
  (ref) => StubCameraService(),
);
