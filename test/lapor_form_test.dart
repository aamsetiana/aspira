// ============================================================================
// ASPIRA — Uji Widget Formulir Buat Laporan 5 Langkah (Issue #4)
// ============================================================================

import 'dart:typed_data';

import 'package:aspira/app/theme.dart';
import 'package:aspira/core/area_bounds.dart';
import 'package:aspira/core/errors.dart';
import 'package:aspira/core/result.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/drafts/data/draft_repository.dart';
import 'package:aspira/features/reports/data/report_repository.dart';
import 'package:aspira/features/reports/presentation/lapor_page.dart';
import 'package:aspira/services/services.dart';
import 'package:aspira/shared/models/models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// 1×1 PNG minimal yang valid untuk Image.memory pada widget test.
final Uint8List _tinyPng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99,
  0x3D, 0x1D, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _FakeCameraService implements CameraService {
  _FakeCameraService({
    this.supportsDirectCamera = true,
    this.denyPermission = false,
  });

  @override
  final bool supportsDirectCamera;
  bool denyPermission;
  bool openedSettings = false;

  @override
  Future<Result<PickedPhoto?>> takePhoto() async {
    if (denyPermission) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'camera_permission_denied',
          message: 'Izin kamera ditolak. Aktifkan di Pengaturan.',
        ),
      );
    }
    return Success(
      PickedPhoto(
        localPath: 'foto-kamera.jpg',
        sizeBytes: 120 * 1024,
        exifStripped: true,
        bytes: _tinyPng,
      ),
    );
  }

  @override
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3}) async {
    return Success([
      PickedPhoto(
        localPath: 'foto-galeri.jpg',
        sizeBytes: 98 * 1024,
        exifStripped: true,
        bytes: _tinyPng,
      ),
    ]);
  }

  @override
  Future<bool> openPermissionSettings() async {
    openedSettings = true;
    return true;
  }
}

class _FakeLocationService implements LocationService {
  _FakeLocationService({
    this.disabled = false,
    this.lat = -6.9275,
    this.lng = 107.7215,
  });

  double accuracy = 8;
  bool disabled;
  double lat;
  double lng;
  bool openedLocationSettings = false;

  @override
  Future<Result<LocationPoint>> getCurrentLocation() async {
    if (disabled) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'location_service_disabled',
          message: 'Layanan lokasi (GPS) belum aktif.',
        ),
      );
    }
    return Success(
      LocationPoint(latitude: lat, longitude: lng, accuracyMeters: accuracy),
    );
  }

  @override
  Stream<LocationPoint> watchPosition() {
    if (disabled) return const Stream.empty();
    return Stream.value(
      LocationPoint(latitude: lat, longitude: lng, accuracyMeters: accuracy),
    );
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }

  @override
  Future<bool> openAppPermissionSettings() async => true;
}

class _FakeGeocodingService implements GeocodingService {
  @override
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async => 'Jl. Merdeka 12, Desa Cantilan';
}

class _FakeConnectivityService implements ConnectivityService {
  _FakeConnectivityService({this.online = true});

  bool online;

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> watchOnline() => Stream.value(online);
}

class _SpyReportRepository extends InMemoryReportRepository {
  int createCalls = 0;
  int retryUploadCalls = 0;
  bool failPhotoOnce = false;
  String? lastRetriedReportId;

  @override
  Future<Result<ReportCreationResult>> createReportWithPhotos(
    CreateReportInput input, {
    required String pelaporId,
    List<PhotoUploadItem> photos = const [],
  }) async {
    createCalls++;
    final res = await super.createReportWithPhotos(
      input,
      pelaporId: pelaporId,
      photos: photos,
    );
    if (!failPhotoOnce) return res;
    failPhotoOnce = false;
    return res.when(
      success: (created) => Success(
        ReportCreationResult(
          report: created.report.copyWith(fotos: const []),
          failedPhotoIndices: const [0],
          photoErrorMessage: 'Koneksi putus saat mengunggah foto.',
        ),
      ),
      failure: Failure.new,
    );
  }

  @override
  Future<Result<Report>> uploadReportPhotos({
    required String reportId,
    required List<PhotoUploadItem> photos,
    PhotoKind kind = PhotoKind.bukti,
  }) async {
    retryUploadCalls++;
    lastRetriedReportId = reportId;
    return super.uploadReportPhotos(
      reportId: reportId,
      photos: photos,
      kind: kind,
    );
  }
}

Widget _wrapLapor({
  required Size viewport,
  required _FakeCameraService camera,
  required _FakeLocationService location,
  required _FakeConnectivityService connectivity,
  required _SpyReportRepository reports,
  required InMemoryDraftRepository drafts,
}) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(
        InMemoryAuthRepository(initialProfile: InMemoryAuthRepository.demoWarga),
      ),
      cameraServiceProvider.overrideWithValue(camera),
      locationServiceProvider.overrideWithValue(location),
      geocodingServiceProvider.overrideWithValue(_FakeGeocodingService()),
      connectivityServiceProvider.overrideWithValue(connectivity),
      reportRepositoryProvider.overrideWithValue(reports),
      draftRepositoryProvider.overrideWithValue(drafts),
    ],
    child: MaterialApp(
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      home: MediaQuery(
        data: MediaQueryData(size: viewport),
        child: const LaporPage(),
      ),
    ),
  );
}

void main() {
  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Alur penuh 5 langkah sampai sukses (compact 360×800)', (tester) async {
    await setViewport(tester, const Size(360, 800));
    final camera = _FakeCameraService();
    final location = _FakeLocationService();
    final connectivity = _FakeConnectivityService();
    final reports = _SpyReportRepository();
    final drafts = InMemoryDraftRepository();

    await tester.pumpWidget(
      _wrapLapor(
        viewport: const Size(360, 800),
        camera: camera,
        location: location,
        connectivity: connectivity,
        reports: reports,
        drafts: drafts,
      ),
    );
    await tester.pumpAndSettle();

    // Langkah 1: Kategori
    await tapVisible(tester, find.text('Lampu Mati'));
    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 2: Ambil foto
    await tapVisible(tester, find.text('Ambil Foto'));
    expect(find.textContaining('EXIF bersih'), findsOneWidget);
    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 3: Ambil GPS + deteksi laporan serupa radius 50 m
    await tapVisible(tester, find.text('Ambil Lokasi GPS'));
    expect(find.text('Akurasi ±8 m'), findsOneWidget);
    expect(find.textContaining('radius 50 m'), findsOneWidget);
    expect(find.text('Dukung Laporan Ini'), findsOneWidget);

    await tapVisible(tester, find.text('Dukung Laporan Ini'));
    expect(find.text('Sudah Didukung · Lihat Detail'), findsOneWidget);

    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 4: Deskripsi & patokan
    await tester.enterText(
      find.byType(TextFormField).first,
      'Lampu jalan di depan musala padam sejak dua hari lalu.',
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'Depan warung kopi',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 5: Ringkasan & kirim
    expect(find.textContaining('Bukan untuk keadaan darurat'), findsNothing);
    await tapVisible(tester, find.text('Kirim Laporan'));

    expect(reports.createCalls, 1);
    expect(find.text('Laporan Terkirim'), findsOneWidget);
  });

  testWidgets('Alur kategori Lainnya menyimpan jenis masalah kustom', (
    tester,
  ) async {
    await setViewport(tester, const Size(360, 800));
    final camera = _FakeCameraService();
    final location = _FakeLocationService();
    final connectivity = _FakeConnectivityService();
    final reports = _SpyReportRepository();
    final drafts = InMemoryDraftRepository();

    await tester.pumpWidget(
      _wrapLapor(
        viewport: const Size(360, 800),
        camera: camera,
        location: location,
        connectivity: connectivity,
        reports: reports,
        drafts: drafts,
      ),
    );
    await tester.pumpAndSettle();

    // Langkah 1: Pilih Lainnya & isi jenis masalah opsional
    await tapVisible(tester, find.text('Lainnya'));
    final customField = find.widgetWithText(
      TextFormField,
      'Jenis masalah lainnya (opsional)',
    );
    expect(customField, findsOneWidget);
    await tester.enterText(customField, 'Pohon tumbang di tepi jalan');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 2: Lewati foto opsional
    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 3: Lewati GPS (pakai titik awal)
    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 4: Deskripsi
    await tester.enterText(
      find.byType(TextFormField).first,
      'Dahan pohon besar patah dan menutupi sebagian badan jalan.',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Lanjut'));

    // Langkah 5: Ringkasan menampilkan jenis masalah kustom & kirim
    expect(
      find.text('Lainnya — Pohon tumbang di tepi jalan'),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Kirim Laporan'));

    expect(reports.createCalls, 1);
    expect(find.text('Laporan Terkirim'), findsOneWidget);

    final listRes = await reports.getMyReports(
      InMemoryAuthRepository.demoWarga.id,
    );
    final created = listRes.dataOrNull!.firstWhere(
      (r) => r.kategori == ReportCategory.lainnya,
    );
    expect(
      created.deskripsi,
      contains('Jenis masalah: Pohon tumbang di tepi jalan'),
    );
  });

  testWidgets('Penolakan izin kamera & fallback pilih berkas', (tester) async {
    await setViewport(tester, const Size(360, 800));
    final camera = _FakeCameraService(denyPermission: true);
    await tester.pumpWidget(
      _wrapLapor(
        viewport: const Size(360, 800),
        camera: camera,
        location: _FakeLocationService(),
        connectivity: _FakeConnectivityService(),
        reports: _SpyReportRepository(),
        drafts: InMemoryDraftRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Jalan Rusak'));
    await tapVisible(tester, find.text('Lanjut'));

    await tapVisible(tester, find.text('Ambil Foto'));
    expect(find.textContaining('Izin kamera ditolak'), findsOneWidget);

    await tapVisible(tester, find.text('Buka Pengaturan'));
    expect(camera.openedSettings, isTrue);

    await tapVisible(tester, find.text('Pilih dari Berkas'));
    expect(find.textContaining('EXIF bersih'), findsOneWidget);
  });

  testWidgets('GPS mati & akurasi rendah (> 50 m) tidak memblokir pengguna', (tester) async {
    await setViewport(tester, const Size(360, 800));
    final location = _FakeLocationService(
      disabled: true,
      lat: SimulationAreaBounds.centerLat,
      lng: SimulationAreaBounds.centerLng,
    );
    await tester.pumpWidget(
      _wrapLapor(
        viewport: const Size(360, 800),
        camera: _FakeCameraService(supportsDirectCamera: false),
        location: location,
        connectivity: _FakeConnectivityService(),
        reports: _SpyReportRepository(),
        drafts: InMemoryDraftRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Sampah'));
    await tapVisible(tester, find.text('Lanjut'));
    await tapVisible(tester, find.text('Lanjut'));

    await tapVisible(tester, find.text('Ambil Lokasi GPS'));
    expect(find.textContaining('GPS'), findsWidgets);
    await tapVisible(tester, find.text('Buka Pengaturan GPS'));
    expect(location.openedLocationSettings, isTrue);

    location
      ..disabled = false
      ..accuracy = 75;
    await tapVisible(tester, find.text('Ambil Lokasi GPS'));
    expect(find.textContaining('Akurasi GPS rendah'), findsOneWidget);

    await tapVisible(tester, find.text('Lanjut'));
    expect(find.text('Deskripsi singkat masalah'), findsOneWidget);
  });

  testWidgets('Gagal unggah foto menjaga laporan & retry tanpa duplikasi', (tester) async {
    await setViewport(tester, const Size(1280, 800));
    final reports = _SpyReportRepository()..failPhotoOnce = true;

    await tester.pumpWidget(
      _wrapLapor(
        viewport: const Size(1280, 800),
        camera: _FakeCameraService(),
        location: _FakeLocationService(),
        connectivity: _FakeConnectivityService(),
        reports: reports,
        drafts: InMemoryDraftRepository(),
      ),
    );
    await tester.pumpAndSettle();

    // Pastikan panel stepper vertikal tampil di layar expanded (1280×800).
    expect(find.text('Rincian & patokan'), findsOneWidget);

    await tapVisible(tester, find.text('Lampu Mati'));
    await tapVisible(tester, find.text('Lanjut'));
    await tapVisible(tester, find.text('Ambil Foto'));
    await tapVisible(tester, find.text('Lanjut'));
    await tapVisible(tester, find.text('Lanjut'));

    await tester.enterText(
      find.byType(TextFormField).first,
      'Lampu penerangan taman mati total sejak malam minggu.',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Lanjut'));

    await tapVisible(tester, find.text('Kirim Laporan'));
    expect(reports.createCalls, 1);
    expect(find.text('Coba Ulang Unggah Foto'), findsOneWidget);

    await tapVisible(tester, find.text('Coba Ulang Unggah Foto'));
    expect(reports.createCalls, 1);
    expect(reports.retryUploadCalls, 1);
    expect(reports.lastRetriedReportId, isNotNull);
    expect(find.text('Laporan Terkirim'), findsOneWidget);
  });

  testWidgets('Saat offline otomatis menyimpan ke draf tanpa kehilangan isian', (tester) async {
    await setViewport(tester, const Size(360, 800));
    final drafts = InMemoryDraftRepository();
    final reports = _SpyReportRepository();

    await tester.pumpWidget(
      _wrapLapor(
        viewport: const Size(360, 800),
        camera: _FakeCameraService(),
        location: _FakeLocationService(),
        connectivity: _FakeConnectivityService(online: false),
        reports: reports,
        drafts: drafts,
      ),
    );
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Jalan Rusak'));
    await tapVisible(tester, find.text('Lanjut'));
    await tapVisible(tester, find.text('Lanjut'));
    await tapVisible(tester, find.text('Lanjut'));

    await tester.enterText(
      find.byType(TextFormField).first,
      'Jalan berlubang parah di dekat jembatan utama.',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Lanjut'));
    await tapVisible(tester, find.text('Kirim Laporan'));

    expect(reports.createCalls, 0);
    expect(await drafts.listDrafts(), hasLength(1));
    expect(find.textContaining('draf'), findsWidgets);
  });
}
