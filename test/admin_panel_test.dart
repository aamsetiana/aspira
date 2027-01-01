// ============================================================================
// ASPIRA — Uji Panel Admin & Modal Ubah Status Laporan (FigCraft 04 · Admin)
// ----------------------------------------------------------------------------
// Memverifikasi Dasbor Admin, Kelola Laporan, Modal Transaksi Ubah Status
// (wajib alasan saat Ditolak, wajib foto hasil saat Selesai, status final),
// Kelola Aspirasi (inline desktop & dialog kompak), Pengaturan Panel Admin,
// serta AppShell Admin (sidebar kaca & dock mengapung).
// ============================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:aspira/app/router.dart';
import 'package:aspira/app/theme.dart';
import 'package:aspira/core/result.dart';
import 'package:aspira/features/admin/presentation/dasbor_admin_page.dart';
import 'package:aspira/features/admin/presentation/kelola_aspirasi_page.dart';
import 'package:aspira/features/admin/presentation/kelola_laporan_page.dart';
import 'package:aspira/features/admin/presentation/pengaturan_admin_page.dart';
import 'package:aspira/features/admin/presentation/widgets/ubah_status_dialog.dart';
import 'package:aspira/features/aspirations/data/aspiration_repository.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/reports/data/report_repository.dart';
import 'package:aspira/features/reports/presentation/widgets/map_style.dart';
import 'package:aspira/services/camera_service.dart';
import 'package:aspira/shared/models/models.dart';
import 'package:aspira/shared/widgets/app_shell.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeTileProvider extends TileProvider {
  _FakeTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(_kValidPngBytes);
  }
}

// PNG 1x1 transparan valid agar Image.memory dapat mendekode tanpa error codec.
final Uint8List _kValidPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakeCameraService implements CameraService {
  @override
  bool get supportsDirectCamera => true;

  @override
  Future<Result<PickedPhoto?>> takePhoto() async => Success(
    PickedPhoto(
      localPath: 'memory/hasil-1.png',
      sizeBytes: _kValidPngBytes.length,
      exifStripped: true,
      bytes: _kValidPngBytes,
      fileName: 'hasil-1.png',
    ),
  );

  @override
  Future<Result<List<PickedPhoto>>> pickFromGallery({int maxCount = 3}) async =>
      Success([
        PickedPhoto(
          localPath: 'memory/hasil-galeri.png',
          sizeBytes: _kValidPngBytes.length,
          exifStripped: true,
          bytes: _kValidPngBytes,
          fileName: 'hasil-galeri.png',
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

Widget _wrapAdmin(
  Widget child, {
  required InMemoryAuthRepository authRepo,
  required InMemoryReportRepository reportRepo,
  required InMemoryAspirationRepository aspirationRepo,
  CameraService? cameraService,
  ThemeMode themeMode = ThemeMode.light,
}) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(authRepo),
      reportRepositoryProvider.overrideWithValue(reportRepo),
      aspirationRepositoryProvider.overrideWithValue(aspirationRepo),
      mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
      if (cameraService != null)
        cameraServiceProvider.overrideWithValue(cameraService),
    ],
    child: MaterialApp(
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: themeMode,
      home: child,
    ),
  );
}

void main() {
  for (final entry in const <String, Size>{
    'compact 360×800': Size(360, 800),
    'medium 800×600': Size(800, 600),
    'expanded 840×800': Size(840, 800),
    'expanded 1280×800': Size(1280, 800),
  }.entries) {
    for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'DasborAdminPage bebas overflow (${entry.key}, ${mode.name})',
        (tester) async {
          _setViewport(tester, entry.value);
          final authRepo = InMemoryAuthRepository(
            initialProfile: InMemoryAuthRepository.demoAdmin,
          );
          final reportRepo = InMemoryReportRepository();
          final aspirationRepo = InMemoryAspirationRepository();
          addTearDown(authRepo.dispose);
          addTearDown(reportRepo.dispose);
          addTearDown(aspirationRepo.dispose);

          await tester.pumpWidget(
            _wrapAdmin(
              const AppShell(
                isAdmin: true,
                currentLocation: Routes.admin,
                child: DasborAdminPage(),
              ),
              authRepo: authRepo,
              reportRepo: reportRepo,
              aspirationRepo: aspirationRepo,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Dasbor Admin'), findsOneWidget);
          if (entry.value.width >= 600) {
            final variant = entry.value.width < 840
                ? 'ikon'
                : mode == ThemeMode.dark
                ? 'gelap'
                : 'cerah';
            expect(
              find.image(AssetImage('assets/images/aspira-$variant.png')),
              findsOneWidget,
            );
          }
          expect(find.text('Total Laporan'), findsOneWidget);
          expect(find.text('Laporan per kategori'), findsOneWidget);
          expect(find.text('Saluran & Drainase'), findsOneWidget);
          expect(find.text('Fasilitas Umum'), findsOneWidget);
          expect(find.text('Lainnya'), findsOneWidget);
          expect(find.text('Distribusi status'), findsOneWidget);
          expect(find.text('Laporan terbaru'), findsOneWidget);
          expect(find.textContaining('Agus Pratama'), findsNothing);
          expect(find.textContaining('demo'), findsNothing);
          expect(find.textContaining('@lesmanafadel'), findsNothing);
        },
      );
    }
  }

  testWidgets('KelolaLaporanPage tabel desktop, filter, pencarian, dan modal', (
    tester,
  ) async {
    _setViewport(tester, const Size(1024, 800));
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoAdmin,
    );
    final reportRepo = InMemoryReportRepository();
    final aspirationRepo = InMemoryAspirationRepository();
    addTearDown(authRepo.dispose);
    addTearDown(reportRepo.dispose);
    addTearDown(aspirationRepo.dispose);

    await tester.pumpWidget(
      _wrapAdmin(
        const AppShell(
          isAdmin: true,
          currentLocation: Routes.adminLaporan,
          child: KelolaLaporanPage(),
        ),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Kelola laporan'), findsWidgets);
    expect(find.text('Pelapor'), findsOneWidget);
    expect(find.textContaining('#A-0148'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '0148');
    await tester.pumpAndSettle();
    expect(find.textContaining('#A-0148'), findsOneWidget);
    expect(find.textContaining('#A-0142'), findsNothing);

    await tester.tap(find.text('Menunggu').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('#A-0148'), findsOneWidget);

    await tester.tap(find.text('Tinjau aduan').first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Tinjau aduan'),
      ),
      findsOneWidget,
    );
    expect(find.text('Ubah status laporan'), findsOneWidget);
    expect(find.text('PILIH STATUS BARU'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
  });

  testWidgets('KelolaLaporanPage compact 360×800 menampilkan segmented bar', (
    tester,
  ) async {
    _setViewport(tester, const Size(360, 800));
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoAdmin,
    );
    final reportRepo = InMemoryReportRepository();
    final aspirationRepo = InMemoryAspirationRepository();
    addTearDown(authRepo.dispose);
    addTearDown(reportRepo.dispose);
    addTearDown(aspirationRepo.dispose);

    await tester.pumpWidget(
      _wrapAdmin(
        const AppShell(
          isAdmin: true,
          currentLocation: Routes.adminLaporan,
          child: KelolaLaporanPage(),
        ),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Laporan'), findsNWidgets(2));
    expect(find.text('Aspirasi'), findsNWidgets(2));
    expect(find.text('Pelapor'), findsNothing);
    expect(find.text('Tinjau aduan'), findsWidgets);
    expect(find.text('Lihat detail'), findsOneWidget);
  });

  testWidgets(
    'showUbahStatusDialog wajib alasan saat Ditolak dan sukses setelah diisi',
    (tester) async {
      _setViewport(tester, const Size(800, 900));
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      final reportRepo = InMemoryReportRepository();
      final aspirationRepo = InMemoryAspirationRepository();
      addTearDown(authRepo.dispose);
      addTearDown(reportRepo.dispose);
      addTearDown(aspirationRepo.dispose);

      final report = (await reportRepo.getReportDetail('rep-0148')).dataOrNull!;

      await tester.pumpWidget(
        _wrapAdmin(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showUbahStatusDialog(context, report: report),
                child: const Text('Buka Modal'),
              ),
            ),
          ),
          authRepo: authRepo,
          reportRepo: reportRepo,
          aspirationRepo: aspirationRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Modal'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Ditolak'));
      await tester.tap(find.text('Ditolak'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan status'));
      await tester.tap(find.text('Simpan status'));
      await tester.pumpAndSettle();
      expect(find.text('Alasan penolakan wajib diisi.'), findsOneWidget);

      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(
        find.byType(TextFormField),
        'Laporan duplikat dengan tiket yang sudah diproses.',
      );
      await tester.ensureVisible(find.text('Simpan status'));
      await tester.tap(find.text('Simpan status'));
      await tester.pumpAndSettle();

      final updated = (await reportRepo.getReportDetail(
        'rep-0148',
      )).dataOrNull!;
      expect(updated.status, ReportStatus.ditolak);
    },
  );

  testWidgets(
    'showUbahStatusDialog wajib foto hasil saat Selesai lalu sukses dengan Image.memory',
    (tester) async {
      _setViewport(tester, const Size(800, 900));
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      final reportRepo = InMemoryReportRepository();
      final aspirationRepo = InMemoryAspirationRepository();
      addTearDown(authRepo.dispose);
      addTearDown(reportRepo.dispose);
      addTearDown(aspirationRepo.dispose);

      final report = (await reportRepo.getReportDetail('rep-0142')).dataOrNull!;

      await tester.pumpWidget(
        _wrapAdmin(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showUbahStatusDialog(context, report: report),
                child: const Text('Buka Modal'),
              ),
            ),
          ),
          authRepo: authRepo,
          reportRepo: reportRepo,
          aspirationRepo: aspirationRepo,
          cameraService: _FakeCameraService(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Modal'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan status'));
      await tester.tap(find.text('Simpan status'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unggah minimal 1 foto hasil untuk menyelesaikan laporan.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Ambil foto'));
      await tester.tap(find.text('Ambil foto'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
        findsOneWidget,
      );
      expect(find.byTooltip('Hapus foto hasil'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan status'));
      await tester.tap(find.text('Simpan status'));
      await tester.pumpAndSettle();

      final updated = (await reportRepo.getReportDetail(
        'rep-0142',
      )).dataOrNull!;
      expect(updated.status, ReportStatus.selesai);
    },
  );

  testWidgets('showUbahStatusDialog status Selesai bersifat final', (
    tester,
  ) async {
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoAdmin,
    );
    final reportRepo = InMemoryReportRepository();
    final aspirationRepo = InMemoryAspirationRepository();
    addTearDown(authRepo.dispose);
    addTearDown(reportRepo.dispose);
    addTearDown(aspirationRepo.dispose);

    final report = (await reportRepo.getReportDetail('rep-0118')).dataOrNull!;

    await tester.pumpWidget(
      _wrapAdmin(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showUbahStatusDialog(context, report: report),
              child: const Text('Buka Modal'),
            ),
          ),
        ),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka Modal'));
    await tester.pumpAndSettle();

    expect(find.text('Alur penanganan'), findsOneWidget);
    expect(find.text('Tahap 4 / 4 · Tuntas'), findsOneWidget);
    expect(
      find.text('Status Selesai bersifat final dan tidak dapat diubah lagi.'),
      findsOneWidget,
    );
    expect(find.text('Simpan status'), findsNothing);
  });

  testWidgets('showUbahStatusDialog menampilkan stepper cabang untuk laporan Ditolak', (
    tester,
  ) async {
    _setViewport(tester, const Size(800, 900));
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoAdmin,
    );
    final reportRepo = InMemoryReportRepository();
    final aspirationRepo = InMemoryAspirationRepository();
    addTearDown(authRepo.dispose);
    addTearDown(reportRepo.dispose);
    addTearDown(aspirationRepo.dispose);

    await reportRepo.changeStatus(
      reportId: 'rep-0148',
      nextStatus: ReportStatus.ditolak,
      adminId: 'demo-admin-1',
      catatan: 'Lokasi berada di luar kewenangan.',
    );
    final rejected = (await reportRepo.getReportDetail('rep-0148')).dataOrNull!;

    await tester.pumpWidget(
      _wrapAdmin(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showUbahStatusDialog(context, report: rejected),
              child: const Text('Buka Ditolak'),
            ),
          ),
        ),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka Ditolak'));
    await tester.pumpAndSettle();

    expect(find.text('Alur penanganan'), findsOneWidget);
    expect(find.text('Perlu dibuka ulang'), findsOneWidget);
    expect(find.text('Buka kembali untuk ditinjau ulang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('KelolaAspirasiPage panel inline desktop dapat menjalankan alur bertahap hingga Selesai', (
    tester,
  ) async {
    _setViewport(tester, const Size(1280, 800));
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoAdmin,
    );
    final reportRepo = InMemoryReportRepository();
    final aspirationRepo = InMemoryAspirationRepository();
    addTearDown(authRepo.dispose);
    addTearDown(reportRepo.dispose);
    addTearDown(aspirationRepo.dispose);

    await tester.pumpWidget(
      _wrapAdmin(
        const AppShell(
          isAdmin: true,
          currentLocation: Routes.adminAspirasi,
          child: KelolaAspirasiPage(),
        ),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('TANGGAPAN RESMI PETUGAS'), findsOneWidget);
    expect(find.text('Tahap 1 / 4'), findsOneWidget);

    // Tahap 1 -> 2: Ditinjau -> Diterima
    await tester.tap(find.text('Diterima').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField),
      'Usulan diterima dan masuk anggaran triwulan berikutnya.',
    );
    await tester.ensureVisible(find.text('Kirim tanggapan'));
    await tester.tap(find.text('Kirim tanggapan'));
    await tester.pumpAndSettle();
    expect(find.text('Tahap 2 / 4'), findsOneWidget);

    // Tahap 2 -> 3: Diterima -> Diproses
    await tester.ensureVisible(find.byType(TextFormField));
    await tester.enterText(
      find.byType(TextFormField),
      'Tim pengadaan mulai menyiapkan tempat sampah pilah.',
    );
    await tester.ensureVisible(find.text('Kirim tanggapan'));
    await tester.tap(find.text('Kirim tanggapan'));
    await tester.pumpAndSettle();
    expect(find.text('Tahap 3 / 4'), findsOneWidget);

    // Tahap 3 -> 4: Diproses -> Selesai (final)
    await tester.ensureVisible(find.byType(TextFormField));
    await tester.enterText(
      find.byType(TextFormField),
      'Tiga titik tempat sampah pilah telah terpasang di RW 04.',
    );
    await tester.ensureVisible(find.text('Kirim tanggapan'));
    await tester.tap(find.text('Kirim tanggapan'));
    await tester.pumpAndSettle();
    expect(find.text('Tahap 4 / 4 · Tuntas'), findsOneWidget);
    expect(
      find.text('Status Selesai bersifat final dan tidak dapat diubah lagi.'),
      findsOneWidget,
    );
    expect(find.text('RIWAYAT TAHAP (3)'), findsOneWidget);
    expect(find.text('Kirim tanggapan'), findsNothing);

    // Uji cabang Belum Dapat Dilaksanakan -> Ditinjau (buka kembali)
    await tester.ensureVisible(
      find.text('Pemasangan cermin cembung di pertigaan gang'),
    );
    await tester.tap(find.text('Pemasangan cermin cembung di pertigaan gang'));
    await tester.pumpAndSettle();
    expect(find.text('Perlu dibuka ulang'), findsOneWidget);
    await tester.ensureVisible(find.text('Kirim tanggapan'));
    await tester.tap(find.text('Kirim tanggapan'));
    await tester.pumpAndSettle();
    expect(find.text('Tahap 1 / 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('KelolaAspirasiPage compact 360×800 dapat menanggapi lewat dialog', (
    tester,
  ) async {
    _setViewport(tester, const Size(360, 800));
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoAdmin,
    );
    final reportRepo = InMemoryReportRepository();
    final aspirationRepo = InMemoryAspirationRepository();
    addTearDown(authRepo.dispose);
    addTearDown(reportRepo.dispose);
    addTearDown(aspirationRepo.dispose);

    await tester.pumpWidget(
      _wrapAdmin(
        const AppShell(
          isAdmin: true,
          currentLocation: Routes.adminAspirasi,
          child: KelolaAspirasiPage(),
        ),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Tulis tanggapan').first);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Diterima'),
      ).last,
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextFormField),
      ),
      'Usulan masuk jadwal musrenbang desa.',
    );
    await tester.ensureVisible(find.text('Simpan tanggapan'));
    await tester.tap(find.text('Simpan tanggapan'));
    await tester.pumpAndSettle();

    expect(find.text('Usulan masuk jadwal musrenbang desa.'), findsOneWidget);
  });

  testWidgets(
    'PengaturanAdminPage menampilkan akun petugas rill dan tanpa data dummy',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      final reportRepo = InMemoryReportRepository();
      final aspirationRepo = InMemoryAspirationRepository();
      addTearDown(authRepo.dispose);
      addTearDown(reportRepo.dispose);
      addTearDown(aspirationRepo.dispose);

      await tester.pumpWidget(
        _wrapAdmin(
          const AppShell(
            isAdmin: true,
            currentLocation: Routes.adminPengaturan,
            child: PengaturanAdminPage(),
          ),
          authRepo: authRepo,
          reportRepo: reportRepo,
          aspirationRepo: aspirationRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Pengaturan panel'), findsOneWidget);
      expect(find.text('Admin Desa Cantilan'), findsWidgets);
      expect(find.text('admin@desa.id'), findsOneWidget);
      expect(find.text('Ganti mode tampilan'), findsOneWidget);
      expect(find.text('Keluar dari panel'), findsOneWidget);
      expect(find.text('Agus Pratama'), findsNothing);
      expect(find.text('Nadia Kusuma'), findsNothing);
      expect(find.text('Rizal Mahendra'), findsNothing);
    },
  );

  for (final entry in const <String, Size>{
    'compact 360×800': Size(360, 800),
    'expanded 1280×800': Size(1280, 800),
  }.entries) {
    for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'Modal tinjau aduan tampilkan peta, foto lokasi, lightbox & peta penuh (${entry.key}, ${mode.name})',
        (tester) async {
          _setViewport(tester, entry.value);
          final authRepo = InMemoryAuthRepository(
            initialProfile: InMemoryAuthRepository.demoAdmin,
          );
          final reportRepo = InMemoryReportRepository();
          final aspirationRepo = InMemoryAspirationRepository();
          addTearDown(authRepo.dispose);
          addTearDown(reportRepo.dispose);
          addTearDown(aspirationRepo.dispose);

          final report = (await reportRepo.getReportDetail(
            'rep-0142',
          )).dataOrNull!;

          await tester.pumpWidget(
            _wrapAdmin(
              Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () =>
                        showUbahStatusDialog(context, report: report),
                    child: const Text('Buka Tinjau'),
                  ),
                ),
              ),
              authRepo: authRepo,
              reportRepo: reportRepo,
              aspirationRepo: aspirationRepo,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Buka Tinjau'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('FOTO DI LOKASI (1)'), findsOneWidget);
          expect(find.text('LOKASI ADUAN'), findsOneWidget);
          expect(find.byType(FlutterMap), findsOneWidget);
          expect(find.text('Citra © Esri, Maxar, Earthstar'), findsOneWidget);
          expect(find.text('Jl. Merdeka 12, Desa Cantilan'), findsOneWidget);
          expect(find.text('-6.927500, 107.721500'), findsOneWidget);
          expect(find.text('Salin koordinat'), findsOneWidget);
          expect(find.text('Buka di Maps'), findsOneWidget);
          expect(find.text('DETAIL LAPORAN'), findsOneWidget);
          expect(find.text('RIWAYAT STATUS (3)'), findsOneWidget);
          expect(
            find.text('Pergantian lampu dijadwalkan minggu ini.'),
            findsOneWidget,
          );

          // Toggle lapisan peta Satelit <-> Standar OSM.
          await tester.ensureVisible(find.byIcon(Icons.layers_rounded));
          await tester.tap(find.byIcon(Icons.layers_rounded));
          await tester.pumpAndSettle();
          expect(find.text('© OpenStreetMap contributors'), findsOneWidget);

          // Buka pratinjau foto di dalam jendela yang sama lalu kembali.
          await tester.ensureVisible(find.text('Perbesar'));
          await tester.tap(find.text('Perbesar'));
          await tester.pumpAndSettle();
          expect(find.byType(Dialog), findsOneWidget);
          expect(find.text('Cubit untuk perbesar'), findsOneWidget);
          await tester.tap(find.byTooltip('Tutup pratinjau foto'));
          await tester.pumpAndSettle();

          // Buka peta penuh di dalam jendela yang sama lalu kembali.
          await tester.ensureVisible(find.byTooltip('Perbesar peta lokasi'));
          await tester.tap(find.byTooltip('Perbesar peta lokasi'));
          await tester.pumpAndSettle();
          expect(find.byType(Dialog), findsOneWidget);
          expect(find.text('Peta lokasi · #A-0142'), findsOneWidget);
          await tester.tap(find.byTooltip('Tutup peta'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'Modal tinjau aduan tampilkan status kosong foto (rep-0148) dan detail lengkap Selesai (rep-0118)',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      final reportRepo = InMemoryReportRepository();
      final aspirationRepo = InMemoryAspirationRepository();
      addTearDown(authRepo.dispose);
      addTearDown(reportRepo.dispose);
      addTearDown(aspirationRepo.dispose);

      final emptyPhotoReport = (await reportRepo.getReportDetail(
        'rep-0148',
      )).dataOrNull!;
      final doneReport = (await reportRepo.getReportDetail(
        'rep-0118',
      )).dataOrNull!;

      await tester.pumpWidget(
        _wrapAdmin(
          Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () =>
                        showUbahStatusDialog(context, report: emptyPhotoReport),
                    child: const Text('Buka Kosong'),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        showUbahStatusDialog(context, report: doneReport),
                    child: const Text('Buka Selesai'),
                  ),
                ],
              ),
            ),
          ),
          authRepo: authRepo,
          reportRepo: reportRepo,
          aspirationRepo: aspirationRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Kosong'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada foto lokasi'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup modal'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Selesai'));
      await tester.pumpAndSettle();
      expect(find.text('FOTO DI LOKASI (1)'), findsOneWidget);
      expect(find.text('FOTO HASIL PENANGANAN (1)'), findsOneWidget);
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(
        find.text('Status Selesai bersifat final dan tidak dapat diubah lagi.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Modal tinjau aduan mencegah tumpukan jendela & menjaga catatan saat beralih foto/peta',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      final reportRepo = InMemoryReportRepository();
      final aspirationRepo = InMemoryAspirationRepository();
      addTearDown(authRepo.dispose);
      addTearDown(reportRepo.dispose);
      addTearDown(aspirationRepo.dispose);

      final report = (await reportRepo.getReportDetail(
        'rep-0142',
      )).dataOrNull!;

      await tester.pumpWidget(
        _wrapAdmin(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  // Dua panggilan beruntun hanya boleh membuka satu jendela.
                  showUbahStatusDialog(context, report: report);
                  showUbahStatusDialog(context, report: report);
                },
                child: const Text('Buka Ganda'),
              ),
            ),
          ),
          authRepo: authRepo,
          reportRepo: reportRepo,
          aspirationRepo: aspirationRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Ganda'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField),
        'Lampu sudah dicek petugas lapangan.',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Perbesar'));
      await tester.tap(find.text('Perbesar'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup pratinjau foto'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byTooltip('Perbesar peta lokasi'));
      await tester.tap(find.byTooltip('Perbesar peta lokasi'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup peta'));
      await tester.pumpAndSettle();

      expect(
        find.text('Lampu sudah dicek petugas lapangan.'),
        findsOneWidget,
      );
      expect(find.byType(Dialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
