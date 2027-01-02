// ============================================================================
// ASPIRA — Uji Widget Peta & Panel Admin (Issues #9, #10, #11)
// ----------------------------------------------------------------------------
// Memverifikasi tidak ada RenderFlex overflow di 360×800, 800×600, dan
// 1280×800 (Cerah & Gelap), atribusi satelit Esri & toggle OSM, interaksi pin
// tanpa menggeser kamera, filter/pencarian peta, LocationPickerMap, serta
// regresi Panel Admin.
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aspira/app/router.dart';
import 'package:aspira/app/theme.dart';
import 'package:aspira/core/area_bounds.dart';
import 'package:aspira/core/result.dart';
import 'package:aspira/features/admin/presentation/dasbor_admin_page.dart';
import 'package:aspira/features/admin/presentation/kelola_aspirasi_page.dart';
import 'package:aspira/features/admin/presentation/kelola_laporan_page.dart';
import 'package:aspira/features/admin/presentation/pengaturan_admin_page.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/reports/presentation/peta_page.dart';
import 'package:aspira/features/reports/presentation/widgets/location_picker_map.dart';
import 'package:aspira/features/reports/presentation/widgets/map_style.dart';
import 'package:aspira/services/location_service.dart';
import 'package:aspira/shared/providers/theme_provider.dart';
import 'package:aspira/shared/widgets/app_shell.dart';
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

class _FakeLiveLocationService implements LocationService {
  final _controller = StreamController<LocationPoint>.broadcast();
  LocationPoint current = const LocationPoint(
    latitude: -6.2088,
    longitude: 106.8456,
    accuracyMeters: 6,
  );

  void emit(LocationPoint point) {
    current = point;
    _controller.add(point);
  }

  Future<void> dispose() => _controller.close();

  @override
  Future<Result<LocationPoint>> getCurrentLocation() async => Success(current);

  @override
  Stream<LocationPoint> watchPosition() => _controller.stream;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppPermissionSettings() async => true;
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
      mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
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
    for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'PetaPage di AppShell bebas overflow & atribusi satelit tampil (${entry.key}, ${mode.name})',
        (tester) async {
          _setViewport(tester, entry.value);
          await tester.pumpWidget(
            _wrap(
              AppShell(
                isAdmin: false,
                currentLocation: Routes.peta,
                child: PetaPage(tileProvider: _FakeTileProvider()),
              ),
              mode: mode,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.textContaining('Esri'), findsOneWidget);
          expect(find.text('Lihat Detail'), findsOneWidget);
          // Identitas pelapor tidak boleh tampil di peta publik.
          expect(find.text('Sari Wulandari'), findsNothing);

          if (entry.value.width < 600) {
            final detailRect = tester.getRect(find.text('Lihat Detail'));
            final dockItemRect = tester.getRect(find.text('Beranda'));
            expect(detailRect.bottom, lessThan(dockItemRect.top));

            final cardRect = tester.getRect(
              find.byKey(const ValueKey('peta-summary-card')),
            );
            final dockSlotRect = tester.getRect(
              find.byKey(const ValueKey('warga-dock-item-0')),
            );
            final dockOuterTop = dockSlotRect.top - 8.0;
            final gap = dockOuterTop - cardRect.bottom;
            expect(gap, inInclusiveRange(6.0, 20.0));
          }
        },
      );
    }

    testWidgets('KelolaLaporanPage adaptif tanpa overflow (${entry.key})', (
      tester,
    ) async {
      _setViewport(tester, entry.value);
      await tester.pumpWidget(_wrap(const KelolaLaporanPage()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Kelola laporan'), findsOneWidget);
      expect(find.text('Tinjau aduan'), findsWidgets);
    });

    testWidgets(
      'DasborAdminPage tampilkan KPI & grafik tanpa overflow (${entry.key})',
      (tester) async {
        _setViewport(tester, entry.value);
        await tester.pumpWidget(_wrap(const DasborAdminPage()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Dasbor Admin'), findsOneWidget);
        expect(find.text('Laporan per kategori'), findsOneWidget);
      },
    );

    testWidgets('KelolaAspirasiPage adaptif tanpa overflow (${entry.key})', (
      tester,
    ) async {
      _setViewport(tester, entry.value);
      await tester.pumpWidget(_wrap(const KelolaAspirasiPage()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Kelola aspirasi'), findsOneWidget);
    });
  }

  testWidgets('PetaPage toggle lapisan Satelit <-> OpenStreetMap', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(_wrap(PetaPage(tileProvider: _FakeTileProvider())));
    await tester.pumpAndSettle();

    expect(find.text('Citra © Esri, Maxar, Earthstar'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.layers_rounded));
    await tester.pumpAndSettle();
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.layers_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Citra © Esri, Maxar, Earthstar'), findsOneWidget);
  });

  testWidgets(
    'PetaPage memilih laporan lain tidak menggeser kamera peta',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(
        _wrap(PetaPage(tileProvider: _FakeTileProvider())),
      );
      await tester.pumpAndSettle();

      final controller = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      final beforeCenter = controller.camera.center;

      expect(find.textContaining('#A-0148'), findsWidgets);
      await tester.tap(find.textContaining('#A-0142').first);
      await tester.pumpAndSettle();

      final afterCenter = controller.camera.center;
      expect(afterCenter.latitude, closeTo(beforeCenter.latitude, 0.000001));
      expect(afterCenter.longitude, closeTo(beforeCenter.longitude, 0.000001));
      expect(find.textContaining('#A-0142'), findsWidgets);
    },
  );

  testWidgets('PetaPage filter kategori dan pencarian memfilter daftar', (
    tester,
  ) async {
    _setViewport(tester, const Size(1280, 800));
    await tester.pumpWidget(_wrap(PetaPage(tileProvider: _FakeTileProvider())));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Lampu ('));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lampu Mati'), findsWidgets);

    await tester.tap(find.textContaining('Semua ('));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '0148');
    await tester.pumpAndSettle();
    expect(find.textContaining('#A-0148'), findsWidgets);
    expect(find.textContaining('#A-0142'), findsNothing);
  });

  testWidgets(
    'LocationPickerMap atribusi satelit, toggle OSM, dan onChanged',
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
      expect(find.text('Citra © Esri, Maxar, Earthstar'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.layers_rounded));
      await tester.pumpAndSettle();
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);

      await tester.tap(find.text('Geser halus'));
      await tester.pumpAndSettle();
      expect(updatedLat, isNotNull);
      expect(updatedLng, isNotNull);
    },
  );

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

  testWidgets('KelolaAspirasiPage menyimpan tanggapan admin di desktop', (
    tester,
  ) async {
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

  testWidgets('PetaPage mengikuti lokasi GPS real-time di luar kotak simulasi lama', (
    tester,
  ) async {
    _setViewport(tester, const Size(1280, 800));
    final liveLoc = _FakeLiveLocationService();
    addTearDown(liveLoc.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [locationServiceProvider.overrideWithValue(liveLoc)],
        child: MaterialApp(
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          home: PetaPage(tileProvider: _FakeTileProvider()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    liveLoc.emit(
      const LocationPoint(
        latitude: -6.2088,
        longitude: 106.8456,
        accuracyMeters: 5,
      ),
    );
    await tester.pumpAndSettle();

    final controller = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;
    expect(find.byType(MapUserLocationDot), findsOneWidget);
    expect(controller.camera.center.latitude, closeTo(-6.2088, 0.0005));
    expect(controller.camera.center.longitude, closeTo(106.8456, 0.0005));

    // Pembaruan posisi berikutnya tetap menggeser titik biru real-time.
    liveLoc.emit(
      const LocationPoint(
        latitude: -6.2095,
        longitude: 106.8462,
        accuracyMeters: 4,
      ),
    );
    await tester.pumpAndSettle();

    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    final userMarker = markerLayer.markers.firstWhere(
      (m) => m.child is MapUserLocationDot,
    );
    expect(userMarker.point.latitude, closeTo(-6.2095, 0.0001));
    expect(userMarker.point.longitude, closeTo(106.8462, 0.0001));
  });
}
