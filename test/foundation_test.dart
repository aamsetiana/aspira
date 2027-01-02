// ============================================================================
// ASPIRA — Uji Fondasi (model, aturan status, wilayah, stub repo, widget, router)
// ============================================================================

import 'package:aspira/app/router.dart';
import 'package:aspira/app/theme.dart';
import 'package:aspira/core/area_bounds.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/reports/data/report_repository.dart';
import 'package:aspira/shared/models/models.dart';
import 'package:aspira/shared/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Model Freezed & JSON', () {
    test('Profile round-trip JSON sesuai skema Supabase', () {
      final profile = Profile(
        id: 'u-1',
        nama: 'Sari Wulandari',
        peran: UserRole.warga,
        dibuatPada: DateTime.utc(2026, 5, 1, 9, 0),
      );
      final json = profile.toJson();
      expect(json['peran'], 'warga');
      expect(json['dibuat_pada'], isA<String>());
      expect(Profile.fromJson(json), equals(profile));
    });

    test('Report, ReportPhoto, StatusHistoryEntry, NearbyReport, Aspiration round-trip', () {
      final now = DateTime.utc(2026, 5, 10, 8, 30);
      final photo = ReportPhoto(
        id: 'p-1',
        reportId: 'r-1',
        jalurFile: 'bukti/1.jpg',
        jenis: PhotoKind.bukti,
        dibuatPada: now,
      );
      expect(ReportPhoto.fromJson(photo.toJson()), equals(photo));

      final history = StatusHistoryEntry(
        id: 'h-1',
        reportId: 'r-1',
        status: ReportStatus.diverifikasi,
        catatan: 'Terverifikasi',
        adminId: 'a-1',
        dibuatPada: now,
      );
      expect(StatusHistoryEntry.fromJson(history.toJson()), equals(history));

      final report = Report(
        id: 'r-1',
        pelaporId: 'u-1',
        kategori: ReportCategory.jalanRusak,
        deskripsi: 'Jalan berlubang cukup dalam di tikungan.',
        latitude: -6.9275,
        longitude: 107.7215,
        dibuatPada: now,
        diperbaruiPada: now,
      );
      final rJson = report.toJson();
      expect(rJson['kategori'], 'jalan_rusak');
      expect(rJson['status'], 'menunggu');
      expect(Report.fromJson(rJson), equals(report));

      final nearby = const NearbyReport(
        id: 'r-1',
        kategori: ReportCategory.lampuMati,
        deskripsi: 'Lampu mati',
        status: ReportStatus.diproses,
        latitude: -6.9275,
        longitude: 107.7215,
        jarakM: 12.5,
        jumlahDukungan: 4,
      );
      expect(NearbyReport.fromJson(nearby.toJson()), equals(nearby));

      final asp = Aspiration(
        id: 'asp-1',
        pembuatId: 'u-1',
        judul: 'Usulan lampu taman',
        isi: 'Mohon dipasang lampu di area taman bermain RW 04.',
        status: AspirationStatus.belumDapatDilaksanakan,
        dibuatPada: now,
        diperbaruiPada: now,
      );
      final aJson = asp.toJson();
      expect(aJson['status'], 'belum_dapat_dilaksanakan');
      expect(Aspiration.fromJson(aJson), equals(asp));

      for (final entry in const {
        AspirationStatus.diproses: 'diproses',
        AspirationStatus.selesai: 'selesai',
      }.entries) {
        final staged = asp.copyWith(status: entry.key);
        final json = staged.toJson();
        expect(json['status'], entry.value);
        expect(Aspiration.fromJson(json), equals(staged));
      }

      final aspHistory = AspirationStatusHistoryEntry(
        id: 'ah-1',
        aspirationId: 'asp-1',
        status: AspirationStatus.diproses,
        catatan: 'Tim teknis sedang bekerja.',
        adminId: 'a-1',
        dibuatPada: now,
      );
      expect(
        AspirationStatusHistoryEntry.fromJson(aspHistory.toJson()),
        equals(aspHistory),
      );
    });

    test('round-trip kategori baru & formatReportDescription', () {
      final now = DateTime.utc(2026, 1, 1);
      for (final entry in const {
        ReportCategory.drainase: 'drainase',
        ReportCategory.fasilitasUmum: 'fasilitas_umum',
        ReportCategory.lainnya: 'lainnya',
      }.entries) {
        final report = Report(
          id: 'r-${entry.value}',
          pelaporId: 'u-1',
          kategori: entry.key,
          deskripsi: 'Uji kategori baru ${entry.key.label}.',
          latitude: -6.9275,
          longitude: 107.7215,
          dibuatPada: now,
          diperbaruiPada: now,
        );
        final json = report.toJson();
        expect(json['kategori'], entry.value);
        expect(entry.key.dbValue, entry.value);
        expect(Report.fromJson(json), equals(report));
      }

      expect(
        formatReportDescription(
          deskripsi: '  Dahan besar menghalangi gang.  ',
          kategoriLainnya: '  Pohon tumbang  ',
          patokan: '  Depan poskamling  ',
        ),
        'Jenis masalah: Pohon tumbang\n'
        'Dahan besar menghalangi gang.\n'
        'Patokan: Depan poskamling',
      );
      expect(
        formatReportDescription(
          deskripsi: 'Saluran air mampet parah.',
          kategoriLainnya: '   ',
        ),
        'Saluran air mampet parah.',
      );
    });
  });

  group('Wilayah simulasi & aturan transisi', () {
    test('isInsideSimulationArea memvalidasi koordinat bumi WGS-84 yang sah', () {
      expect(
        isInsideSimulationArea(
          SimulationAreaBounds.centerLat,
          SimulationAreaBounds.centerLng,
        ),
        isTrue,
      );
      expect(isInsideSimulationArea(-6.5000, 107.7200), isTrue);
      expect(isInsideSimulationArea(-6.2088, 106.8456), isTrue);
      expect(isInsideSimulationArea(-95.0, 107.7200), isFalse);
      expect(isInsideSimulationArea(-6.2088, 200.0), isFalse);
      expect(isInsideSimulationArea(double.nan, 107.7200), isFalse);
    });

    test('allowedNextTransitions mengikuti RANCANGAN §6.1', () {
      expect(
        ReportStatus.menunggu.allowedNextTransitions,
        [ReportStatus.diverifikasi, ReportStatus.ditolak],
      );
      expect(ReportStatus.selesai.isFinal, isTrue);
      expect(ReportStatus.selesai.allowedNextTransitions, isEmpty);
    });

    test('AspirationStatusX.allowedNextTransitions mengikuti alur bertahap 0010', () {
      expect(
        AspirationStatus.ditinjau.allowedNextTransitions,
        [
          AspirationStatus.diterima,
          AspirationStatus.belumDapatDilaksanakan,
        ],
      );
      expect(
        AspirationStatus.diterima.allowedNextTransitions,
        [AspirationStatus.diproses],
      );
      expect(
        AspirationStatus.diproses.allowedNextTransitions,
        [AspirationStatus.selesai],
      );
      expect(
        AspirationStatus.belumDapatDilaksanakan.allowedNextTransitions,
        [AspirationStatus.ditinjau],
      );
      expect(AspirationStatus.selesai.isFinal, isTrue);
      expect(AspirationStatus.selesai.allowedNextTransitions, isEmpty);
    });
  });

  group('InMemoryReportRepository', () {
    test('menolak status Ditolak tanpa alasan', () async {
      final repo = InMemoryReportRepository();
      addTearDown(repo.dispose);

      final result = await repo.changeStatus(
        reportId: 'rep-0148',
        nextStatus: ReportStatus.ditolak,
        adminId: 'demo-admin-1',
      );
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull?.code, '23514');
    });

    test('menolak status Selesai tanpa foto hasil lalu menerima bila berfoto', () async {
      final repo = InMemoryReportRepository();
      addTearDown(repo.dispose);

      final gagal = await repo.changeStatus(
        reportId: 'rep-0142',
        nextStatus: ReportStatus.selesai,
        adminId: 'demo-admin-1',
      );
      expect(gagal.isFailure, isTrue);

      final berhasil = await repo.changeStatus(
        reportId: 'rep-0142',
        nextStatus: ReportStatus.selesai,
        adminId: 'demo-admin-1',
        catatan: 'Lampu sudah diganti.',
        hasilFotoPaths: const ['demo/hasil.jpg'],
      );
      expect(berhasil.isSuccess, isTrue);
      expect(berhasil.dataOrNull?.status, ReportStatus.selesai);
      expect(berhasil.dataOrNull?.riwayatStatus.last.status, ReportStatus.selesai);

      final finalCheck = await repo.changeStatus(
        reportId: 'rep-0142',
        nextStatus: ReportStatus.menunggu,
        adminId: 'demo-admin-1',
      );
      expect(finalCheck.isFailure, isTrue);
    });

    test('toggleSupport mengubah status dukungan dan hitungan', () async {
      final repo = InMemoryReportRepository();
      addTearDown(repo.dispose);

      final initial = (await repo.getReportDetail('rep-0142')).dataOrNull!;
      final toggled = (await repo.toggleSupport(
        reportId: 'rep-0142',
        wargaId: 'demo-warga-1',
      ))
          .dataOrNull!;
      expect(toggled.didukungOlehSaya, isTrue);
      expect(toggled.jumlahDukungan, initial.jumlahDukungan + 1);
    });
  });

  group('Widget bersama', () {
    testWidgets('StatusBadge selalu menampilkan label teks', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(
            body: StatusBadge(status: ReportStatus.diproses),
          ),
        ),
      );
      expect(find.text('Diproses'), findsOneWidget);
    });

    testWidgets('EmergencyNoticeBanner menampilkan peringatan 112', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: EmergencyNoticeBanner()),
        ),
      );
      expect(find.textContaining('112'), findsOneWidget);
    });
  });

  group('Redirect Router', () {
    testWidgets('belum masuk diarahkan ke /masuk', (tester) async {
      final authState = ValueNotifier(const AuthState(loading: false));
      addTearDown(authState.dispose);
      final router = buildRouter(authState);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: buildLightTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Selamat datang'), findsOneWidget);
    });

    testWidgets('warga yang membuka /admin dialihkan ke /beranda', (tester) async {
      final authState = ValueNotifier(
        const AuthState(userId: 'u-1', isAdmin: false, loading: false),
      );
      addTearDown(authState.dispose);
      final router = buildRouter(authState, initialLocation: Routes.admin);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: buildLightTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Laporan terbaru di sekitar'), findsOneWidget);
    });

    testWidgets('admin yang membuka /masuk dialihkan ke /admin', (tester) async {
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      addTearDown(authRepo.dispose);
      final authState = ValueNotifier(
        const AuthState(userId: 'a-1', isAdmin: true, loading: false),
      );
      addTearDown(authState.dispose);
      final router = buildRouter(authState, initialLocation: Routes.masuk);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
          child: MaterialApp.router(
            theme: buildLightTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dasbor Admin'), findsOneWidget);
    });

    testWidgets('perpindahan tab Warga & Admin halus serta menjaga state cabang', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final wargaAuth = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoWarga,
      );
      addTearDown(wargaAuth.dispose);
      final wargaState = ValueNotifier(
        const AuthState(userId: 'u-1', isAdmin: false, loading: false),
      );
      addTearDown(wargaState.dispose);
      final wargaRouter = buildRouter(wargaState);
      addTearDown(wargaRouter.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(wargaAuth)],
          child: MaterialApp.router(
            theme: buildDarkTheme(),
            routerConfig: wargaRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      void expectPillAligned(String pillKey, String itemKey) {
        final pill = tester.getRect(find.byKey(ValueKey(pillKey)));
        final item = tester.getRect(find.byKey(ValueKey(itemKey)));
        expect(pill.left, closeTo(item.left, 0.5));
        expect(pill.right, closeTo(item.right, 0.5));
        expect(pill.top, closeTo(item.top, 0.5));
        expect(pill.bottom, closeTo(item.bottom, 0.5));
      }

      // Ubah segmen Beranda ke Progres, lalu pindah ke Aspirasi -> Profil -> Beranda.
      expectPillAligned('warga-dock-pill', 'warga-dock-item-0');
      await tester.tap(find.text('Progres'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Progres laporan di sekitar'), findsOneWidget);

      await tester.tap(find.text('Aspirasi').last);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.text('Aspirasi warga'), findsOneWidget);
      expectPillAligned('warga-dock-pill', 'warga-dock-item-3');

      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      expect(find.text('Sari Wulandari'), findsOneWidget);
      expectPillAligned('warga-dock-pill', 'warga-dock-item-4');

      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      // State segmen Progres tetap terjaga oleh StatefulShellRoute.
      expect(find.textContaining('Progres laporan di sekitar'), findsOneWidget);
      expectPillAligned('warga-dock-pill', 'warga-dock-item-0');
      expect(tester.takeException(), isNull);

      // Admin branch transitions
      final adminAuth = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      addTearDown(adminAuth.dispose);
      final adminState = ValueNotifier(
        const AuthState(userId: 'a-1', isAdmin: true, loading: false),
      );
      addTearDown(adminState.dispose);
      final adminRouter = buildRouter(
        adminState,
        initialLocation: Routes.admin,
      );
      addTearDown(adminRouter.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(adminAuth)],
          child: MaterialApp.router(
            theme: buildDarkTheme(),
            routerConfig: adminRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dasbor Admin'), findsOneWidget);
      expectPillAligned('admin-dock-pill', 'admin-dock-item-0');

      await tester.tap(find.text('Laporan').last);
      await tester.pumpAndSettle();
      expect(find.text('Kelola laporan'), findsOneWidget);
      expectPillAligned('admin-dock-pill', 'admin-dock-item-1');

      await tester.tap(find.text('Aspirasi').last);
      await tester.pumpAndSettle();
      expect(find.text('Kelola aspirasi'), findsOneWidget);
      expectPillAligned('admin-dock-pill', 'admin-dock-item-2');

      await tester.tap(find.text('Pengaturan').last);
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan panel'), findsOneWidget);
      expectPillAligned('admin-dock-pill', 'admin-dock-item-3');
      expect(tester.takeException(), isNull);
    });
  });
}
