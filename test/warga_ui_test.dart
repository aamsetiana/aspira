// ============================================================================
// ASPIRA — Uji Widget UI Warga (Issues #6, #7, #8)
// ----------------------------------------------------------------------------
// Memverifikasi tidak ada RenderFlex overflow di 360×800, 800×600, dan
// 1280×800, dukungan foto hasil penanganan, serta interaksi utama.
// ============================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:aspira/app/theme.dart';
import 'package:aspira/core/result.dart';
import 'package:aspira/features/aspirations/data/aspiration_repository.dart';
import 'package:aspira/features/aspirations/presentation/aspirasi_page.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/auth/presentation/profil_page.dart';
import 'package:aspira/features/reports/data/report_repository.dart';
import 'package:aspira/features/reports/presentation/beranda_page.dart';
import 'package:aspira/features/reports/presentation/detail_laporan_page.dart';
import 'package:aspira/features/reports/presentation/laporan_saya_page.dart';
import 'package:aspira/features/reports/presentation/widgets/map_style.dart';
import 'package:aspira/services/services.dart';
import 'package:aspira/shared/models/models.dart';
import 'package:aspira/shared/providers/theme_provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final Uint8List _kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakeTileProvider extends TileProvider {
  _FakeTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_kTinyPng);
}

class _FakeCameraService implements CameraService {
  @override
  bool get supportsDirectCamera => true;

  @override
  Future<Result<PickedPhoto?>> takePhoto() async => Success(
    PickedPhoto(
      localPath: 'demo/kamera-edit.png',
      sizeBytes: _kTinyPng.length,
      exifStripped: true,
      bytes: _kTinyPng,
    ),
  );

  @override
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3}) async =>
      Success([
        PickedPhoto(
          localPath: 'demo/galeri-edit.png',
          sizeBytes: _kTinyPng.length,
          exifStripped: true,
          bytes: _kTinyPng,
        ),
      ]);

  @override
  Future<bool> openPermissionSettings() async => true;
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrap(Widget child, {AuthRepository? authRepo, ThemeMode? mode}) {
  return ProviderScope(
    overrides: [
      if (authRepo != null) authRepositoryProvider.overrideWithValue(authRepo),
    ],
    child: Consumer(
      builder: (context, ref, _) => MaterialApp(
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: mode ?? ref.watch(themeModeProvider),
        home: child,
      ),
    ),
  );
}

void main() {
  const viewports = <String, Size>{
    'compact 360×800': Size(360, 800),
    'medium 800×600': Size(800, 600),
    'expanded 1280×800': Size(1280, 800),
  };

  for (final entry in viewports.entries) {
    testWidgets('BerandaPage bersih tanpa overflow (${entry.key})', (tester) async {
      _setViewport(tester, entry.value);
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoWarga,
      );
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(_wrap(const BerandaPage(), authRepo: authRepo));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Bukan untuk keadaan darurat'), findsNothing);
      expect(find.textContaining('Laporan terbaru di sekitar'), findsOneWidget);
    });

    testWidgets('LaporanSayaPage bersih tanpa overflow (${entry.key})', (tester) async {
      _setViewport(tester, entry.value);
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoWarga,
      );
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(_wrap(const LaporanSayaPage(), authRepo: authRepo));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Laporan saya'), findsOneWidget);
    });

    testWidgets('DetailLaporanPage tampilkan foto hasil (${entry.key})', (tester) async {
      _setViewport(tester, entry.value);
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoWarga,
      );
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(
        _wrap(
          const DetailLaporanPage(reportId: 'rep-0118'),
          authRepo: authRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Foto hasil penanganan'), findsOneWidget);
      expect(find.text('Progres penanganan'), findsOneWidget);
    });

    testWidgets('AspirasiPage bersih tanpa overflow (${entry.key})', (tester) async {
      _setViewport(tester, entry.value);
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoWarga,
      );
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(_wrap(const AspirasiPage(), authRepo: authRepo));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Aspirasi warga'), findsOneWidget);
    });

    testWidgets('ProfilPage bersih tanpa overflow (${entry.key})', (tester) async {
      _setViewport(tester, entry.value);
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoWarga,
      );
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(_wrap(const ProfilPage(), authRepo: authRepo));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Sari Wulandari'), findsOneWidget);
    });
  }

  testWidgets('DetailLaporanPage tombol dukung mengubah jumlah dukungan', (tester) async {
    _setViewport(tester, const Size(390, 844));
    final reportRepo = InMemoryReportRepository();
    addTearDown(reportRepo.dispose);
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoWarga,
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          reportRepositoryProvider.overrideWithValue(reportRepo),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const DetailLaporanPage(reportId: 'rep-0142'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('24'), findsOneWidget);
    await tester.tap(find.text('Dukung laporan ini'));
    await tester.pumpAndSettle();

    expect(find.text('25'), findsOneWidget);
  });

  testWidgets('AspirasiPage ganti tab & buka dialog tulis usulan', (tester) async {
    _setViewport(tester, const Size(390, 844));
    final aspRepo = InMemoryAspirationRepository();
    addTearDown(aspRepo.dispose);
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoWarga,
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          aspirationRepositoryProvider.overrideWithValue(aspRepo),
        ],
        child: MaterialApp(
          theme: buildDarkTheme(),
          home: const AspirasiPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Populer'));
    await tester.pumpAndSettle();
    expect(find.text('Perbaikan trotoar depan SDN'), findsOneWidget);

    await tester.tap(find.text('Usulan'));
    await tester.pumpAndSettle();
    expect(find.text('Tulis usulan baru'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DetailLaporanPage tampilkan Edit & Hapus hanya saat Menunggu milik warga', (tester) async {
    _setViewport(tester, const Size(390, 844));
    final reportRepo = InMemoryReportRepository();
    addTearDown(reportRepo.dispose);
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoWarga,
    );
    addTearDown(authRepo.dispose);

    // Tambah foto bukti awal pada rep-0148 untuk menguji hapus foto staged & batal.
    await reportRepo.uploadReportPhotos(
      reportId: 'rep-0148',
      photos: [
        PhotoUploadItem(
          bytes: _kTinyPng,
          localPath: 'demo/awal-edit.png',
          exifStripped: true,
        ),
      ],
      kind: PhotoKind.bukti,
    );

    // rep-0148: milik warga, status Menunggu -> Edit & Hapus tampil
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          reportRepositoryProvider.overrideWithValue(reportRepo),
          cameraServiceProvider.overrideWithValue(_FakeCameraService()),
          mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const DetailLaporanPage(reportId: 'rep-0148'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit laporan'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);

    // Uji Batal tidak menghapus foto lama.
    await tester.ensureVisible(find.text('Edit laporan'));
    await tester.tap(find.text('Edit laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Foto bukti (1 / 3)'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Hapus foto'));
    await tester.tap(find.byTooltip('Hapus foto'));
    await tester.pumpAndSettle();
    expect(find.text('Foto bukti (0 / 3)'), findsOneWidget);
    await tester.ensureVisible(find.text('Batal'));
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    final afterCancel = (await reportRepo.getReportDetail('rep-0148')).dataOrNull!;
    expect(afterCancel.fotos.length, 1);

    // Buka lagi, hapus foto lama, tambah foto baru dari galeri, buka peta, & ubah deskripsi/alamat.
    await tester.ensureVisible(find.text('Edit laporan'));
    await tester.tap(find.text('Edit laporan'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Hapus foto'));
    await tester.tap(find.byTooltip('Hapus foto'));
    await tester.pumpAndSettle();
    expect(find.text('Foto bukti (0 / 3)'), findsOneWidget);

    await tester.ensureVisible(find.text('Pilih Galeri'));
    await tester.tap(find.text('Pilih Galeri'));
    await tester.pumpAndSettle();
    expect(find.text('Foto bukti (1 / 3)'), findsOneWidget);

    await tester.ensureVisible(find.text('Ubah di peta'));
    await tester.tap(find.text('Ubah di peta'));
    await tester.pumpAndSettle();
    expect(find.text('Tutup peta'), findsOneWidget);

    final addrField = find.widgetWithText(TextField, 'Alamat (opsional)');
    await tester.ensureVisible(addrField);
    await tester.enterText(addrField, 'Jl. Balai Desa No. 10');

    final descField = find.widgetWithText(TextField, 'Deskripsi');
    await tester.ensureVisible(descField);
    await tester.enterText(
      descField,
      'Deskripsi sudah diperbarui warga sebelum diterima admin.',
    );
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Deskripsi sudah diperbarui warga sebelum diterima admin.'),
      findsOneWidget,
    );
    final updated = (await reportRepo.getReportDetail('rep-0148')).dataOrNull!;
    expect(updated.alamat, 'Jl. Balai Desa No. 10');
    expect(updated.fotos.length, 1);
    expect(updated.fotos.first.jalurFile, 'demo/galeri-edit.png');

    // rep-0142: milik warga, status Diproses -> Edit & Hapus tersembunyi
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          reportRepositoryProvider.overrideWithValue(reportRepo),
          cameraServiceProvider.overrideWithValue(_FakeCameraService()),
          mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const DetailLaporanPage(reportId: 'rep-0142'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit laporan'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
  });

  testWidgets('LaporanSayaPage hanya tampilkan Edit & Hapus pada laporan Menunggu lalu hapus berhasil', (tester) async {
    _setViewport(tester, const Size(390, 844));
    final reportRepo = InMemoryReportRepository();
    addTearDown(reportRepo.dispose);
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoWarga,
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          reportRepositoryProvider.overrideWithValue(reportRepo),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const LaporanSayaPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Hanya rep-0148 yang masih Menunggu dari 3 laporan milik warga demo.
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);

    await tester.ensureVisible(find.text('Hapus'));
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus laporan ini?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
    final remaining = await reportRepo.getMyReports(
      InMemoryAuthRepository.demoWarga.id,
    );
    expect(
      remaining.dataOrNull!.any((r) => r.id == 'rep-0148'),
      isFalse,
    );
    // Hapus laporan yang sudah diproses harus ditolak repository.
    final blocked = await reportRepo.deleteReport('rep-0142');
    expect(blocked.isFailure, isTrue);
  });

  testWidgets('AspirasiPage edit & hapus hanya tersedia saat Ditinjau milik warga', (tester) async {
    _setViewport(tester, const Size(390, 844));
    final aspRepo = InMemoryAspirationRepository();
    addTearDown(aspRepo.dispose);
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoWarga,
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          aspirationRepositoryProvider.overrideWithValue(aspRepo),
        ],
        child: MaterialApp(
          theme: buildDarkTheme(),
          home: const AspirasiPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Hanya asp-2 yang milik warga demo dan berstatus Ditinjau.
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);

    // Edit aspirasi
    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Judul usulan'),
      'Pengadaan tempat sampah pilah RW 04 revisi',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Pengadaan tempat sampah pilah RW 04 revisi'),
      findsOneWidget,
    );

    // Hapus aspirasi
    await tester.ensureVisible(find.text('Hapus'));
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus aspirasi ini?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(
      find.text('Pengadaan tempat sampah pilah RW 04 revisi'),
      findsNothing,
    );

    // Aspirasi yang sudah diterima admin tidak boleh dihapus maupun diedit.
    final delAccepted = await aspRepo.deleteAspiration('asp-1');
    expect(delAccepted.isFailure, isTrue);
    final editAccepted = await aspRepo.updateMyAspiration(
      aspirationId: 'asp-1',
      judul: 'Judul paksa ubah',
      isi: 'Isi paksa ubah setelah diterima admin.',
    );
    expect(editAccepted.isFailure, isTrue);
    expect(
      delAccepted.when(success: (_) => '', failure: (e) => e.code),
      'rls_blocked',
    );
  });

  for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'AspirasiPage detail tampilkan stepper tahap & riwayat tanpa overflow (360×800, ${mode.name})',
      (tester) async {
        _setViewport(tester, const Size(360, 800));
        final aspRepo = InMemoryAspirationRepository();
        addTearDown(aspRepo.dispose);
        final authRepo = InMemoryAuthRepository(
          initialProfile: InMemoryAuthRepository.demoWarga,
        );
        addTearDown(authRepo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(authRepo),
              aspirationRepositoryProvider.overrideWithValue(aspRepo),
            ],
            child: MaterialApp(
              theme: buildLightTheme(),
              darkTheme: buildDarkTheme(),
              themeMode: mode,
              home: const AspirasiPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Selesai').first);
        await tester.pumpAndSettle();

        final target = find.text('Pembangunan taman baca RT 02');
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Tahap tindak lanjut'), findsOneWidget);
        expect(find.text('Tahap 4 / 4 · Tuntas'), findsOneWidget);
        expect(find.text('Riwayat tindak lanjut'), findsOneWidget);
        expect(
          find.text('Disetujui dalam rapat musrenbang desa.'),
          findsOneWidget,
        );
      },
    );
  }
}
