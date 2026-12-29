// ============================================================================
// ASPIRA — Uji asap & transisi tema terpadu
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §14.1 (jenis pengujian)
// ============================================================================

import 'package:aspira/app/theme.dart';
import 'package:aspira/shared/providers/theme_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Tema', () {
    test('tema terang memakai Material 3', () {
      final theme = buildLightTheme();
      expect(theme.useMaterial3, isTrue);
    });

    test('tema gelap memakai Material 3', () {
      final theme = buildDarkTheme();
      expect(theme.useMaterial3, isTrue);
    });

    test('warna status berbeda satu sama lain', () {
      final colors = {
        StatusColors.menunggu,
        StatusColors.diverifikasi,
        StatusColors.diproses,
        StatusColors.selesai,
        StatusColors.ditolak,
      };
      expect(colors.length, 5, reason: 'setiap status harus mudah dibedakan');
    });

    test('tombol memenuhi area sentuh minimal 48 dp', () {
      final theme = buildLightTheme();
      final size = theme.filledButtonTheme.style?.minimumSize?.resolve({});
      expect(size, isNotNull);
      expect(size!.height, greaterThanOrEqualTo(48));
    });

    test('AspiraThemeTokens terpasang dan lerp Cerah -> Gelap berjalan mulus', () {
      final lightTokens = buildLightTheme().extension<AspiraThemeTokens>();
      final darkTokens = buildDarkTheme().extension<AspiraThemeTokens>();

      expect(lightTokens, isNotNull);
      expect(darkTokens, isNotNull);
      expect(lightTokens!.darkBlend, 0.0);
      expect(darkTokens!.darkBlend, 1.0);

      final mid = lightTokens.lerp(darkTokens, 0.5);
      expect(mid.darkBlend, closeTo(0.5, 0.001));
      expect(
        mid.backgroundTop,
        Color.lerp(lightTokens.backgroundTop, darkTokens.backgroundTop, 0.5),
      );
      expect(
        mid.background,
        Color.lerp(lightTokens.background, darkTokens.background, 0.5),
      );
      expect(
        mid.backgroundBottom,
        Color.lerp(
          lightTokens.backgroundBottom,
          darkTokens.backgroundBottom,
          0.5,
        ),
      );
      expect(
        mid.glass,
        Color.lerp(lightTokens.glass, darkTokens.glass, 0.5),
      );
      expect(
        mid.dockBg,
        Color.lerp(lightTokens.dockBg, darkTokens.dockBg, 0.5),
      );
      expect(
        mid.statusDiproses.bg,
        Color.lerp(
          lightTokens.statusDiproses.bg,
          darkTokens.statusDiproses.bg,
          0.5,
        ),
      );
      expect(
        mid.statusDiproses.fg,
        Color.lerp(
          lightTokens.statusDiproses.fg,
          darkTokens.statusDiproses.fg,
          0.5,
        ),
      );
    });
  });

  group('ThemeModeNotifier', () {
    test('toggleLightDark langsung berpindah dari ThemeMode.system pada ketukan pertama', () {
      final containerDark = ProviderContainer();
      addTearDown(containerDark.dispose);
      expect(containerDark.read(themeModeProvider), ThemeMode.system);
      containerDark
          .read(themeModeProvider.notifier)
          .toggleLightDark(Brightness.dark);
      expect(containerDark.read(themeModeProvider), ThemeMode.light);
      containerDark
          .read(themeModeProvider.notifier)
          .toggleLightDark(Brightness.light);
      expect(containerDark.read(themeModeProvider), ThemeMode.dark);

      final containerLight = ProviderContainer();
      addTearDown(containerLight.dispose);
      containerLight
          .read(themeModeProvider.notifier)
          .toggleLightDark(Brightness.light);
      expect(containerLight.read(themeModeProvider), ThemeMode.dark);
    });
  });
}
