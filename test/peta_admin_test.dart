// ============================================================================
// ASPIRA — Uji Widget Peta & Panel Admin (Issues #9, #10, #11)
// ----------------------------------------------------------------------------
// Memverifikasi tidak ada RenderFlex overflow di 360×800, 800×600, dan
// 1280×800, atribusi peta, interaksi pin, filter laporan, grafik dasbor,
// tanggapan aspirasi admin, serta pengaturan panel.
// ============================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:aspira/app/theme.dart';
import 'package:aspira/core/area_bounds.dart';
import 'package:aspira/features/admin/presentation/dasbor_admin_page.dart';
import 'package:aspira/features/admin/presentation/kelola_aspirasi_page.dart';
import 'package:aspira/features/admin/presentation/kelola_laporan_page.dart';
import 'package:aspira/features/admin/presentation/pengaturan_admin_page.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/reports/presentation/peta_page.dart';
import 'package:aspira/features/reports/presentation/widgets/location_picker_map.dart';
import 'package:aspira/shared/providers/theme_provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeTileProvider extends TileProvider {
  _FakeTileProvider();

  static final Uint8List _transparentPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(_transparentPng);
  }
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrap(Widget child, {AuthRepository? authRepo}) {
  return ProviderScope(
    overrides: [
      if (authRepo != null) authRepositoryProvider.overrideWithValue(authRepo),
    ],
    child: Consumer(
      builder: (context, ref, _) => MaterialApp(
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: ref.watch(themeModeProvider),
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
    testWidgets('PetaPage tampilkan peta & atribusi tanpa overflow (${entry.key})',
        (tester) async {
      _setViewport(tester, entry.value);
      await tester.pumpWidget(
        _wrap(PetaPage(tileProvider: _FakeTileProvider())),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Peta Laporan'), findsOneWidget);
      expect(
        find.textContaining('OpenStreetMap', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Lihat Detail'), findsOneWidget);
    });

    testWidgets('KelolaLaporanPage adaptif tanpa overflow (${entry.key})',
        (tester) async {
      _setViewport(tester, entry.value);
      await tester.pumpWidget(_wrap(const KelolaLaporanPage()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Kelola laporan'), findsOneWidget);
      expect(find.text('Ubah status'), findsWidgets);
    });

    testWidgets('DasborAdminPage tampilkan KPI & grafik tanpa overflow (${entry.key})',
        (tester) async {
      _setViewport(tester, entry.value);
      await tester.pumpWidget(_wrap(const DasborAdminPage()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Dasbor Admin'), findsOneWidget);
      expect(find.text('Laporan per kategori'), findsOneWidget);
    });

    testWidgets('KelolaAspirasiPage adaptif tanpa overflow (${entry.key})',
        (tester) async {
      _setViewport(tester, entry.value);
      await tester.pumpWidget(_wrap(const KelolaAspirasiPage()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Kelola aspirasi'), findsOneWidget);
    });
  }

  testWidgets('LocationPickerMap memanggil onChanged saat tombol geser ditekan',
      (tester) async {
    _setViewport(tester, const Size(420, 700));
    double? updatedLat;
    double? updatedLng;

    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: LocationPickerMap(
              initialLatitude: SimulationAreaBounds.centerLat,
              initialLongitude: SimulationAreaBounds.centerLng,
              tileProvider: _FakeTileProvider(),
              onChanged: (lat, lng) {
                updatedLat = lat;
                updatedLng = lng;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Geser halus'));
    await tester.pumpAndSettle();

    expect(updatedLat, isNotNull);
    expect(updatedLng, isNotNull);
  });

  testWidgets('PengaturanAdminPage bisa mengganti mode tema', (tester) async {
    _setViewport(tester, const Size(1280, 800));
    final authRepo = InMemoryAuthRepository(
      initialProfile: InMemoryAuthRepository.demoAdmin,
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      _wrap(const PengaturanAdminPage(), authRepo: authRepo),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Pengaturan panel'), findsOneWidget);
    await tester.ensureVisible(find.text('Ganti mode tampilan'));
    await tester.tap(find.text('Ganti mode tampilan'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('KelolaAspirasiPage menyimpan tanggapan admin di desktop',
      (tester) async {
    _setViewport(tester, const Size(1280, 800));
    await tester.pumpWidget(_wrap(const KelolaAspirasiPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Diterima').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).last,
      'Usulan diterima dan masuk agenda minggu depan.',
    );
    await tester.ensureVisible(find.text('Kirim tanggapan'));
    await tester.tap(find.text('Kirim tanggapan'));
    await tester.pumpAndSettle();

    expect(find.text('Tanggapan aspirasi berhasil disimpan.'), findsOneWidget);
  });
}
