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
import 'package:aspira/services/camera_service.dart';
import 'package:aspira/shared/models/models.dart';
import 'package:aspira/shared/widgets/app_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
          expect(find.text('Total Laporan'), findsOneWidget);
          expect(find.text('Laporan per kategori'), findsOneWidget);
          expect(find.text('Distribusi status'), findsOneWidget);
          expect(find.text('Laporan terbaru'), findsOneWidget);
          expect(find.textContaining('Drainase'), findsNothing);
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

    await tester.tap(find.text('Ubah status'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah status laporan'), findsOneWidget);
    expect(find.text('PILIH STATUS BARU'), findsOneWidget);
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
    expect(find.text('Ubah status'), findsWidgets);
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

      await tester.tap(find.text('Ditolak'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan status'));
      await tester.pumpAndSettle();
      expect(find.text('Alasan penolakan wajib diisi.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField),
        'Laporan duplikat dengan tiket yang sudah diproses.',
      );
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

      await tester.tap(find.text('Simpan status'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unggah minimal 1 foto hasil untuk menyelesaikan laporan.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Ambil foto'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(Image), findsOneWidget);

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

    expect(
      find.text('Status Selesai bersifat final dan tidak dapat diubah lagi.'),
      findsOneWidget,
    );
    expect(find.text('Simpan status'), findsNothing);
  });

  testWidgets('KelolaAspirasiPage panel inline desktop dapat kirim tanggapan', (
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

    await tester.tap(find.text('Diterima').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField),
      'Usulan diterima dan masuk anggaran triwulan berikutnya.',
    );
    await tester.tap(find.text('Kirim tanggapan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Tanggapan aspirasi berhasil disimpan.'),
      findsOneWidget,
    );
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
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextFormField),
      ),
      'Usulan masuk jadwal musrenbang desa.',
    );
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
}
