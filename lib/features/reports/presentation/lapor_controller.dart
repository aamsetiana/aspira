// ============================================================================
// ASPIRA — Controller Formulir Buat Laporan 5 Langkah (Pemilik: @aamsetiana, #4)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §5.1, §5.2, §6.2, §7.1, §12, §13
//
// Menangani:
// - State 5 langkah (Kategori → Foto → Lokasi/50 m → Deskripsi → Kirim)
// - Kamera langsung (mobile) / pemilih berkas (desktop/web), maks. 3 foto
// - Penolakan izin kamera/lokasi + pembukaan pengaturan perangkat
// - GPS + akurasi meter (peringatan > 50 m non-blocking) + reverse geocode
// - Deteksi laporan serupa radius 50 m + dukungan langsung
// - Fallback draf offline & retry foto gagal tanpa duplikasi laporan
// ============================================================================

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/area_bounds.dart';
import '../../../core/errors.dart';
import '../../../shared/models/models.dart';
import '../../../services/services.dart';
import '../../auth/data/auth_repository.dart';
import '../../drafts/data/draft_repository.dart';
import '../data/report_repository.dart';

const int kLaporTotalSteps = 5;

class LaporFormState {
  const LaporFormState({
    this.currentStep = 0,
    this.kategori,
    this.kategoriLainnya = '',
    this.photos = const [],
    this.isPickingPhoto = false,
    this.photoPermissionError,
    this.latitude = SimulationAreaBounds.centerLat,
    this.longitude = SimulationAreaBounds.centerLng,
    this.userLatitude,
    this.userLongitude,
    this.manualPinOverride = false,
    this.accuracyMeters,
    this.isFetchingLocation = false,
    this.locationError,
    this.alamat = '',
    this.alamatVersion = 0,
    this.isGeocoding = false,
    this.nearbyReports = const [],
    this.isCheckingNearby = false,
    this.supportingNearbyId,
    this.supportedNearbyReportIds = const {},
    this.deskripsi = '',
    this.patokan = '',
    this.isSubmitting = false,
    this.submitError,
    this.savedReport,
    this.failedPhotoIndices = const [],
    this.failedPhotoMessage,
    this.isRetryingPhotos = false,
    this.savedAsDraft = false,
    this.draftId,
  });

  final int currentStep;
  final ReportCategory? kategori;
  final String kategoriLainnya;
  final List<PickedPhoto> photos;
  final bool isPickingPhoto;
  final AppError? photoPermissionError;

  final double latitude;
  final double longitude;
  final double? userLatitude;
  final double? userLongitude;
  final bool manualPinOverride;
  final double? accuracyMeters;
  final bool isFetchingLocation;
  final AppError? locationError;

  final String alamat;
  final int alamatVersion;
  final bool isGeocoding;

  final List<NearbyReport> nearbyReports;
  final bool isCheckingNearby;
  final String? supportingNearbyId;
  final Set<String> supportedNearbyReportIds;

  final String deskripsi;
  final String patokan;

  final bool isSubmitting;
  final String? submitError;

  final Report? savedReport;
  final List<int> failedPhotoIndices;
  final String? failedPhotoMessage;
  final bool isRetryingPhotos;

  final bool savedAsDraft;
  final String? draftId;

  bool get isLowAccuracy => accuracyMeters != null && accuracyMeters! > 50;

  bool get isInsideArea => isInsideSimulationArea(latitude, longitude);

  bool get hasFailedPhotos =>
      savedReport != null && failedPhotoIndices.isNotEmpty;

  bool get isFullySubmitted =>
      savedReport != null && failedPhotoIndices.isEmpty;

  int get combinedDeskripsiLength => formatReportDescription(
    deskripsi: deskripsi,
    kategoriLainnya:
        kategori == ReportCategory.lainnya ? kategoriLainnya : null,
    patokan: patokan,
  ).length;

  bool canAdvanceFrom(int step) => switch (step) {
    0 => kategori != null,
    1 => photos.length <= PickedPhoto.maxPhotoCount,
    2 => isInsideArea,
    3 => deskripsi.trim().length >= 10 && combinedDeskripsiLength <= 1000,
    4 =>
      kategori != null &&
          isInsideArea &&
          deskripsi.trim().length >= 10 &&
          combinedDeskripsiLength <= 1000,
    _ => false,
  };

  bool isStepCompleted(int step) {
    if (isFullySubmitted) return true;
    return step < currentStep && canAdvanceFrom(step);
  }

  static const Object _unset = Object();

  LaporFormState copyWith({
    int? currentStep,
    Object? kategori = _unset,
    String? kategoriLainnya,
    List<PickedPhoto>? photos,
    bool? isPickingPhoto,
    Object? photoPermissionError = _unset,
    double? latitude,
    double? longitude,
    Object? userLatitude = _unset,
    Object? userLongitude = _unset,
    bool? manualPinOverride,
    Object? accuracyMeters = _unset,
    bool? isFetchingLocation,
    Object? locationError = _unset,
    String? alamat,
    int? alamatVersion,
    bool? isGeocoding,
    List<NearbyReport>? nearbyReports,
    bool? isCheckingNearby,
    Object? supportingNearbyId = _unset,
    Set<String>? supportedNearbyReportIds,
    String? deskripsi,
    String? patokan,
    bool? isSubmitting,
    Object? submitError = _unset,
    Object? savedReport = _unset,
    List<int>? failedPhotoIndices,
    Object? failedPhotoMessage = _unset,
    bool? isRetryingPhotos,
    bool? savedAsDraft,
    Object? draftId = _unset,
  }) {
    return LaporFormState(
      currentStep: currentStep ?? this.currentStep,
      kategori:
          identical(kategori, _unset) ? this.kategori : kategori as ReportCategory?,
      kategoriLainnya: kategoriLainnya ?? this.kategoriLainnya,
      photos: photos ?? this.photos,
      isPickingPhoto: isPickingPhoto ?? this.isPickingPhoto,
      photoPermissionError: identical(photoPermissionError, _unset)
          ? this.photoPermissionError
          : photoPermissionError as AppError?,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      userLatitude: identical(userLatitude, _unset)
          ? this.userLatitude
          : userLatitude as double?,
      userLongitude: identical(userLongitude, _unset)
          ? this.userLongitude
          : userLongitude as double?,
      manualPinOverride: manualPinOverride ?? this.manualPinOverride,
      accuracyMeters: identical(accuracyMeters, _unset)
          ? this.accuracyMeters
          : accuracyMeters as double?,
      isFetchingLocation: isFetchingLocation ?? this.isFetchingLocation,
      locationError: identical(locationError, _unset)
          ? this.locationError
          : locationError as AppError?,
      alamat: alamat ?? this.alamat,
      alamatVersion: alamatVersion ?? this.alamatVersion,
      isGeocoding: isGeocoding ?? this.isGeocoding,
      nearbyReports: nearbyReports ?? this.nearbyReports,
      isCheckingNearby: isCheckingNearby ?? this.isCheckingNearby,
      supportingNearbyId: identical(supportingNearbyId, _unset)
          ? this.supportingNearbyId
          : supportingNearbyId as String?,
      supportedNearbyReportIds:
          supportedNearbyReportIds ?? this.supportedNearbyReportIds,
      deskripsi: deskripsi ?? this.deskripsi,
      patokan: patokan ?? this.patokan,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError: identical(submitError, _unset)
          ? this.submitError
          : submitError as String?,
      savedReport: identical(savedReport, _unset)
          ? this.savedReport
          : savedReport as Report?,
      failedPhotoIndices: failedPhotoIndices ?? this.failedPhotoIndices,
      failedPhotoMessage: identical(failedPhotoMessage, _unset)
          ? this.failedPhotoMessage
          : failedPhotoMessage as String?,
      isRetryingPhotos: isRetryingPhotos ?? this.isRetryingPhotos,
      savedAsDraft: savedAsDraft ?? this.savedAsDraft,
      draftId: identical(draftId, _unset) ? this.draftId : draftId as String?,
    );
  }
}

class LaporController extends Notifier<LaporFormState> {
  static const _uuid = Uuid();
  bool _alive = true;
  StreamSubscription<LocationPoint>? _locationSub;

  @override
  LaporFormState build() {
    _alive = true;
    ref.onDispose(() {
      _alive = false;
      _locationSub?.cancel();
      _locationSub = null;
    });
    return const LaporFormState();
  }

  double _approxDistanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  void _startLiveLocationTracking() {
    if (_locationSub != null) return;
    _locationSub = ref.read(locationServiceProvider).watchPosition().listen(
      (point) {
        if (!_alive) return;
        final prevLat = state.latitude;
        final prevLng = state.longitude;
        if (state.manualPinOverride) {
          state = state.copyWith(
            userLatitude: point.latitude,
            userLongitude: point.longitude,
          );
          return;
        }
        final movedSignificantly = _approxDistanceMeters(
              prevLat,
              prevLng,
              point.latitude,
              point.longitude,
            ) >
            15;
        state = state.copyWith(
          latitude: point.latitude,
          longitude: point.longitude,
          userLatitude: point.latitude,
          userLongitude: point.longitude,
          accuracyMeters: point.accuracyMeters,
          locationError: null,
        );
        if (state.alamat.isEmpty || movedSignificantly) {
          unawaited(
            _refreshAddressAndNearby(point.latitude, point.longitude),
          );
        }
      },
      onError: (_) {},
    );
  }

  void _onEnterLocationStep() {
    _startLiveLocationTracking();
    if (!state.manualPinOverride && state.userLatitude == null) {
      unawaited(fetchGpsLocation());
    } else {
      unawaited(checkNearbyReports());
    }
  }

  void selectCategory(ReportCategory category) {
    state = state.copyWith(
      kategori: category,
      kategoriLainnya:
          category == ReportCategory.lainnya ? state.kategoriLainnya : '',
      submitError: null,
    );
  }

  void updateKategoriLainnya(String value) {
    state = state.copyWith(kategoriLainnya: value, submitError: null);
  }

  void goToStep(int target) {
    if (target < 0 || target >= kLaporTotalSteps) return;
    if (target <= state.currentStep) {
      state = state.copyWith(currentStep: target, submitError: null);
      if (target == 2) {
        _onEnterLocationStep();
      }
      return;
    }
    for (var s = 0; s < target; s++) {
      if (!state.canAdvanceFrom(s)) return;
    }
    state = state.copyWith(currentStep: target, submitError: null);
    if (target == 2) {
      _onEnterLocationStep();
    }
  }

  void nextStep() {
    if (state.currentStep >= kLaporTotalSteps - 1) return;
    if (!state.canAdvanceFrom(state.currentStep)) return;
    final next = state.currentStep + 1;
    state = state.copyWith(currentStep: next, submitError: null);
    if (next == 2) {
      _onEnterLocationStep();
    }
  }

  void prevStep() {
    if (state.currentStep <= 0) return;
    state = state.copyWith(
      currentStep: state.currentStep - 1,
      submitError: null,
    );
  }

  Future<void> takePhoto() async {
    if (state.isPickingPhoto) return;
    final remaining = PickedPhoto.maxPhotoCount - state.photos.length;
    if (remaining <= 0) {
      state = state.copyWith(
        photoPermissionError: const AppError(
          kind: ErrorKind.validation,
          code: 'photo_limit',
          message: 'Maksimal 3 foto bukti per laporan.',
        ),
      );
      return;
    }

    state = state.copyWith(
      isPickingPhoto: true,
      photoPermissionError: null,
    );
    final result = await ref.read(cameraServiceProvider).takePhoto();
    if (!_alive) return;

    result.when(
      success: (photo) {
        state = state.copyWith(
          isPickingPhoto: false,
          photos: photo == null ? state.photos : [...state.photos, photo],
          photoPermissionError: null,
        );
      },
      failure: (error) {
        state = state.copyWith(
          isPickingPhoto: false,
          photoPermissionError: error,
        );
      },
    );
  }

  Future<void> pickFromGallery() async {
    if (state.isPickingPhoto) return;
    final remaining = PickedPhoto.maxPhotoCount - state.photos.length;
    if (remaining <= 0) {
      state = state.copyWith(
        photoPermissionError: const AppError(
          kind: ErrorKind.validation,
          code: 'photo_limit',
          message: 'Maksimal 3 foto bukti per laporan.',
        ),
      );
      return;
    }

    state = state.copyWith(
      isPickingPhoto: true,
      photoPermissionError: null,
    );
    final result = await ref
        .read(cameraServiceProvider)
        .pickFromGallery(maxCount: remaining);
    if (!_alive) return;

    result.when(
      success: (picked) {
        final merged = [...state.photos, ...picked]
            .take(PickedPhoto.maxPhotoCount)
            .toList();
        state = state.copyWith(
          isPickingPhoto: false,
          photos: merged,
          photoPermissionError: null,
        );
      },
      failure: (error) {
        state = state.copyWith(
          isPickingPhoto: false,
          photoPermissionError: error,
        );
      },
    );
  }

  void removePhotoAt(int index) {
    if (index < 0 || index >= state.photos.length) return;
    final next = [...state.photos]..removeAt(index);
    state = state.copyWith(photos: next, photoPermissionError: null);
  }

  Future<bool> openCameraSettings() {
    return ref.read(cameraServiceProvider).openPermissionSettings();
  }

  Future<void> fetchGpsLocation() async {
    if (state.isFetchingLocation) return;
    state = state.copyWith(
      isFetchingLocation: true,
      locationError: null,
    );
    final result = await ref.read(locationServiceProvider).getCurrentLocation();
    if (!_alive) return;

    final point = result.when(
      success: (data) => data,
      failure: (error) {
        state = state.copyWith(
          isFetchingLocation: false,
          locationError: error,
        );
        return null;
      },
    );
    if (point == null) return;

    state = state.copyWith(
      latitude: point.latitude,
      longitude: point.longitude,
      userLatitude: point.latitude,
      userLongitude: point.longitude,
      manualPinOverride: false,
      accuracyMeters: point.accuracyMeters,
      isFetchingLocation: false,
      locationError: null,
    );
    await _refreshAddressAndNearby(point.latitude, point.longitude);
  }

  Future<void> updateLocation(double latitude, double longitude) async {
    state = state.copyWith(
      latitude: latitude,
      longitude: longitude,
      manualPinOverride: true,
      accuracyMeters: null,
      locationError: null,
    );
    await _refreshAddressAndNearby(latitude, longitude);
  }

  Future<void> _refreshAddressAndNearby(
    double latitude,
    double longitude,
  ) async {
    state = state.copyWith(isGeocoding: true, isCheckingNearby: true);
    final geocoder = ref.read(geocodingServiceProvider);
    final repo = ref.read(reportRepositoryProvider);

    final addressFuture = geocoder.reverseGeocode(
      latitude: latitude,
      longitude: longitude,
    );
    final nearbyFuture = repo.findNearbyReports(
      latitude: latitude,
      longitude: longitude,
      radiusMeters: 50,
      category: state.kategori,
    );

    final address = await addressFuture;
    final nearbyResult = await nearbyFuture;
    if (!_alive) return;

    // Abaikan hasil usang jika koordinat sudah berubah selama menunggu.
    if (state.latitude != latitude || state.longitude != longitude) return;

    final nextAlamat = address != null && address.trim().isNotEmpty
        ? address.trim()
        : state.alamat;
    final bumpVersion = nextAlamat != state.alamat;

    state = state.copyWith(
      alamat: nextAlamat,
      alamatVersion: bumpVersion ? state.alamatVersion + 1 : state.alamatVersion,
      isGeocoding: false,
      isCheckingNearby: false,
      nearbyReports: nearbyResult.when(
        success: (items) => items,
        failure: (_) => state.nearbyReports,
      ),
    );
  }

  Future<void> checkNearbyReports() async {
    if (state.isCheckingNearby) return;
    final lat = state.latitude;
    final lng = state.longitude;
    state = state.copyWith(isCheckingNearby: true);

    final result = await ref.read(reportRepositoryProvider).findNearbyReports(
      latitude: lat,
      longitude: lng,
      radiusMeters: 50,
      category: state.kategori,
    );
    if (!_alive) return;
    if (state.latitude != lat || state.longitude != lng) return;

    state = state.copyWith(
      isCheckingNearby: false,
      nearbyReports: result.when(
        success: (items) => items,
        failure: (_) => state.nearbyReports,
      ),
    );
  }

  Future<void> supportNearbyReport(String reportId) async {
    final profile = ref.read(currentProfileProvider);
    if (profile == null || state.supportingNearbyId != null) return;

    state = state.copyWith(supportingNearbyId: reportId, submitError: null);
    final result = await ref.read(reportRepositoryProvider).toggleSupport(
      reportId: reportId,
      wargaId: profile.id,
    );
    if (!_alive) return;

    result.when(
      success: (updated) {
        final nextSupported = {...state.supportedNearbyReportIds};
        if (updated.didukungOlehSaya) {
          nextSupported.add(reportId);
        } else {
          nextSupported.remove(reportId);
        }
        final updatedNearby = [
          for (final item in state.nearbyReports)
            if (item.id == reportId)
              item.copyWith(jumlahDukungan: updated.jumlahDukungan)
            else
              item,
        ];
        state = state.copyWith(
          supportingNearbyId: null,
          supportedNearbyReportIds: nextSupported,
          nearbyReports: updatedNearby,
        );
      },
      failure: (error) {
        state = state.copyWith(
          supportingNearbyId: null,
          submitError: error.message,
        );
      },
    );
  }

  Future<bool> openLocationSettings() {
    return ref.read(locationServiceProvider).openLocationSettings();
  }

  Future<bool> openLocationAppSettings() {
    return ref.read(locationServiceProvider).openAppPermissionSettings();
  }

  void updateAlamat(String value) {
    state = state.copyWith(alamat: value);
  }

  void updateDeskripsi(String value) {
    state = state.copyWith(deskripsi: value, submitError: null);
  }

  void updatePatokan(String value) {
    state = state.copyWith(patokan: value, submitError: null);
  }

  Future<void> saveAsDraft({String? reasonMessage}) async {
    final category = state.kategori ?? ReportCategory.jalanRusak;
    final id = state.draftId ?? 'draft-${_uuid.v4()}';
    final draft = ReportDraft(
      id: id,
      kategori: category,
      kategoriLainnya: category == ReportCategory.lainnya &&
              state.kategoriLainnya.trim().isNotEmpty
          ? state.kategoriLainnya.trim()
          : null,
      deskripsi: state.deskripsi.trim(),
      latitude: state.latitude,
      longitude: state.longitude,
      dibuatPada: DateTime.now(),
      alamat: state.alamat.trim().isEmpty ? null : state.alamat.trim(),
      patokan: state.patokan.trim().isEmpty ? null : state.patokan.trim(),
      fotoPaths: [for (final p in state.photos) p.localPath],
    );
    await ref.read(draftRepositoryProvider).saveDraft(draft);
    if (!_alive) return;
    state = state.copyWith(
      isSubmitting: false,
      savedAsDraft: true,
      draftId: id,
      submitError: reasonMessage,
    );
  }

  Future<void> submitReport() async {
    if (state.isSubmitting) return;
    if (state.hasFailedPhotos) {
      await retryFailedPhotos();
      return;
    }

    final kategori = state.kategori;
    if (kategori == null) {
      state = state.copyWith(
        submitError: 'Pilih kategori laporan terlebih dahulu.',
      );
      return;
    }
    if (!state.isInsideArea) {
      state = state.copyWith(
        submitError: 'Titik lokasi berada di luar batas wilayah layanan.',
      );
      return;
    }
    if (state.deskripsi.trim().length < 10) {
      state = state.copyWith(
        submitError: 'Deskripsi laporan minimal 10 karakter.',
      );
      return;
    }
    if (state.combinedDeskripsiLength > 1000) {
      state = state.copyWith(
        submitError: 'Deskripsi dan patokan maksimal 1000 karakter.',
      );
      return;
    }

    final profile = ref.read(currentProfileProvider);
    if (profile == null) {
      state = state.copyWith(
        submitError: 'Sesi akun tidak ditemukan. Silakan masuk kembali.',
      );
      return;
    }

    state = state.copyWith(isSubmitting: true, submitError: null);

    final online = await ref.read(connectivityServiceProvider).isOnline;
    if (!_alive) return;
    if (!online) {
      await saveAsDraft(
        reasonMessage:
            'Tidak ada koneksi internet. Laporan disimpan sebagai draf agar isian tidak hilang.',
      );
      return;
    }

    final input = CreateReportInput(
      kategori: kategori,
      kategoriLainnya: kategori == ReportCategory.lainnya &&
              state.kategoriLainnya.trim().isNotEmpty
          ? state.kategoriLainnya.trim()
          : null,
      deskripsi: state.deskripsi.trim(),
      latitude: state.latitude,
      longitude: state.longitude,
      alamat: state.alamat.trim().isEmpty ? null : state.alamat.trim(),
      patokan: state.patokan.trim().isEmpty ? null : state.patokan.trim(),
      fotoPaths: [for (final p in state.photos) p.localPath],
    );

    final uploadItems = [
      for (final p in state.photos)
        if (p.bytes != null)
          PhotoUploadItem(
            bytes: p.bytes!,
            localPath: p.localPath,
            exifStripped: p.exifStripped,
          ),
    ];

    final result = await ref.read(reportRepositoryProvider).createReportWithPhotos(
      input,
      pelaporId: profile.id,
      photos: uploadItems,
    );
    if (!_alive) return;

    await result.when(
      success: (created) async {
        final previousDraftId = state.draftId;
        if (previousDraftId != null) {
          await ref.read(draftRepositoryProvider).deleteDraft(previousDraftId);
        }
        if (!_alive) return;
        ref.invalidate(myReportsProvider);
        state = state.copyWith(
          isSubmitting: false,
          savedReport: created.report,
          failedPhotoIndices: created.failedPhotoIndices,
          failedPhotoMessage: created.photoErrorMessage,
          savedAsDraft: false,
          draftId: null,
          submitError: null,
        );
      },
      failure: (error) async {
        if (error.kind == ErrorKind.network || error.kind == ErrorKind.timeout) {
          await saveAsDraft(
            reasonMessage:
                'Gagal terhubung ke server. Isian otomatis disimpan sebagai draf offline.',
          );
          return;
        }
        state = state.copyWith(
          isSubmitting: false,
          submitError: error.message,
        );
      },
    );
  }

  Future<void> retryFailedPhotos() async {
    final saved = state.savedReport;
    if (saved == null ||
        state.failedPhotoIndices.isEmpty ||
        state.isRetryingPhotos) {
      return;
    }

    final retryItems = <PhotoUploadItem>[];
    for (final idx in state.failedPhotoIndices) {
      if (idx >= 0 && idx < state.photos.length) {
        final p = state.photos[idx];
        if (p.bytes != null) {
          retryItems.add(
            PhotoUploadItem(
              bytes: p.bytes!,
              localPath: p.localPath,
              exifStripped: p.exifStripped,
            ),
          );
        }
      }
    }

    if (retryItems.isEmpty) {
      state = state.copyWith(
        failedPhotoMessage:
            'Data foto tidak tersedia untuk diunggah ulang. Pilih kembali foto Anda.',
      );
      return;
    }

    state = state.copyWith(isRetryingPhotos: true, failedPhotoMessage: null);
    final result = await ref.read(reportRepositoryProvider).uploadReportPhotos(
      reportId: saved.id,
      photos: retryItems,
      kind: PhotoKind.bukti,
    );
    if (!_alive) return;

    result.when(
      success: (updated) {
        ref.invalidate(myReportsProvider);
        ref.invalidate(reportDetailProvider(updated.id));
        state = state.copyWith(
          isRetryingPhotos: false,
          savedReport: updated,
          failedPhotoIndices: const [],
          failedPhotoMessage: null,
        );
      },
      failure: (error) {
        state = state.copyWith(
          isRetryingPhotos: false,
          failedPhotoMessage: error.message,
        );
      },
    );
  }

  void reset() {
    _locationSub?.cancel();
    _locationSub = null;
    state = const LaporFormState();
  }
}

final laporControllerProvider =
    NotifierProvider.autoDispose<LaporController, LaporFormState>(
  LaporController.new,
);
