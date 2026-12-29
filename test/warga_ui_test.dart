// ============================================================================
// ASPIRA — Uji Widget UI Warga (Issues #6, #7, #8)
// ----------------------------------------------------------------------------
// Memverifikasi tidak ada RenderFlex overflow di 360×800, 800×600, dan
// 1280×800, dukungan foto hasil penanganan, serta interaksi utama.
// ============================================================================

import 'package:aspira/app/theme.dart';
import 'package:aspira/features/aspirations/data/aspiration_repository.dart';
import 'package:aspira/features/aspirations/presentation/aspirasi_page.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/auth/presentation/profil_page.dart';
import 'package:aspira/features/reports/data/report_repository.dart';
import 'package:aspira/features/reports/presentation/beranda_page.dart';
import 'package:aspira/features/reports/presentation/detail_laporan_page.dart';
import 'package:aspira/features/reports/presentation/laporan_saya_page.dart';
import 'package:aspira/shared/providers/theme_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
}
