// ============================================================================
// ASPIRA — Uji Panel Admin & Modal Ubah Status Laporan (Issue #5)
// ----------------------------------------------------------------------------
// Memverifikasi Dasbor Admin, Kelola Laporan, Modal Transaksi Ubah Status
// (wajib alasan saat Ditolak, wajib foto hasil saat Selesai, status final),
// Kelola Aspirasi, dan Pengaturan Panel Admin.
// ============================================================================

import 'dart:convert';
import 'dart:typed_data';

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
      home: child,
    ),
  );
}

void main() {
  for (final entry in const <String, Size>{
    'compact 360×800': Size(360, 800),
    'expanded 1280×800': Size(1280, 800),
  }.entries) {
    testWidgets('DasborAdminPage menampilkan KPI rill tanpa teks stub (${entry.key})', (tester) async {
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
          const DasborAdminPage(),
          authRepo: authRepo,
          reportRepo: reportRepo,
          aspirationRepo: aspirationRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Total Laporan'), findsOneWidget);
      expect(find.text('Distribusi Status & Kategori'), findsOneWidget);
      expect(find.text('Ringkasan Aspirasi'), findsOneWidget);
      expect(find.textContaining('demo'), findsNothing);
      expect(find.textContaining('@lesmanafadel'), findsNothing);
    });
  }

  testWidgets('KelolaLaporanPage filter status, pencarian, dan buka modal status', (tester) async {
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
        const KelolaLaporanPage(),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('#A-0148'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '0148');
    await tester.pumpAndSettle();
    expect(find.textContaining('#A-0148'), findsOneWidget);
    expect(find.textContaining('#A-0142'), findsNothing);

    await tester.tap(find.text('Menunggu').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('#A-0148'), findsOneWidget);

    await tester.tap(find.text('Ubah Status'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih status tujuan'), findsOneWidget);
  });

  testWidgets('showUbahStatusDialog wajib alasan saat Ditolak dan sukses setelah diisi', (tester) async {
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
    await tester.tap(find.text('Simpan Status'));
    await tester.pumpAndSettle();
    expect(find.text('Alasan penolakan wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField),
      'Laporan duplikat dengan tiket yang sudah diproses.',
    );
    await tester.tap(find.text('Simpan Status'));
    await tester.pumpAndSettle();

    final updated = (await reportRepo.getReportDetail('rep-0148')).dataOrNull!;
    expect(updated.status, ReportStatus.ditolak);
  });

  testWidgets('showUbahStatusDialog wajib foto hasil saat Selesai lalu sukses dengan Image.memory', (tester) async {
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

    // Tanpa foto harus gagal
    await tester.tap(find.text('Simpan Status'));
    await tester.pumpAndSettle();
    expect(
      find.text('Unggah minimal 1 foto hasil untuk menyelesaikan laporan.'),
      findsOneWidget,
    );

    // Ambil foto hasil valid
    await tester.tap(find.text('Ambil Foto'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.text('Simpan Status'));
    await tester.pumpAndSettle();

    final updated = (await reportRepo.getReportDetail('rep-0142')).dataOrNull!;
    expect(updated.status, ReportStatus.selesai);
  });

  testWidgets('showUbahStatusDialog status Selesai bersifat final', (tester) async {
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
    expect(find.text('Simpan Status'), findsNothing);
  });

  testWidgets('KelolaAspirasiPage dapat menanggapi aspirasi dan mengubah status', (tester) async {
    _setViewport(tester, const Size(900, 800));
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
        const KelolaAspirasiPage(),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tanggapi').first);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Diterima'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'Usulan diterima dan masuk anggaran triwulan berikutnya.',
    );
    await tester.tap(find.text('Simpan Tanggapan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Usulan diterima dan masuk anggaran triwulan berikutnya.'),
      findsOneWidget,
    );
  });

  testWidgets('PengaturanAdminPage menampilkan akun admin rill dan toggle tema', (tester) async {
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
        const PengaturanAdminPage(),
        authRepo: authRepo,
        reportRepo: reportRepo,
        aspirationRepo: aspirationRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin Desa Cantilan'), findsOneWidget);
    expect(find.text('admin@desa.id'), findsOneWidget);
    expect(find.text('Ganti tema (Terang / Gelap)'), findsOneWidget);
  });
}
