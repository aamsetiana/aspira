// ============================================================================
// ASPIRA — State tema aplikasi (Terang / Gelap / Sistem)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) => state = mode;

  /// Mengganti Cerah ↔ Gelap pada ketukan pertama walau awalnya `ThemeMode.system`.
  void toggleLightDark([Brightness? currentBrightness]) {
    state = switch (state) {
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.system =>
        currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
    };
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
