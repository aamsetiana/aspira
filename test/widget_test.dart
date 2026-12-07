// ============================================================================
// ASPIRA — Uji asap
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §14.1 (jenis pengujian)
//
// Uji ini menjaga agar fondasi tetap bisa dikompilasi dan tema terbangun.
// Uji perilaku yang sebenarnya ditambahkan bertahap mulai minggu 2.
// ============================================================================

import 'package:aspira/app/theme.dart';
import 'package:flutter_test/flutter_test.dart';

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
  });
}
