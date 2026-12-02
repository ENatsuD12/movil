import 'package:flutter/material.dart';

import '../../core/mvvm/posly_view_model.dart';

/// Estado global de la aplicación: tema claro/oscuro.
///
/// `PoslyApp` escucha este ViewModel con `ListenableBuilder` y le pasa el
/// estado y el callback a `PoslyShell` para que `SettingsScreen` pueda
/// alternar el tema sin conocer el resto de la app.
class AppViewModel extends PoslyViewModel {
  AppViewModel({ThemeMode initialThemeMode = ThemeMode.light})
    : _themeMode = initialThemeMode;

  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Alterna entre claro y oscuro. Se conserva el comportamiento actual: la
  /// app inicia en claro y cada toque intercambia el modo.
  void toggleTheme() {
    setThemeMode(isDarkMode ? ThemeMode.light : ThemeMode.dark);
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notify();
  }

  void setDarkMode(bool value) {
    setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
  }
}
