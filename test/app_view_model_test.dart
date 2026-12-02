import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/app/viewmodels/app_view_model.dart';

void main() {
  group('AppViewModel', () {
    test('inicia en modo claro', () {
      final vm = AppViewModel();

      expect(vm.themeMode, ThemeMode.light);
      expect(vm.isDarkMode, isFalse);

      vm.dispose();
    });

    test('toggleTheme alterna claro y oscuro', () {
      final vm = AppViewModel();

      vm.toggleTheme();
      expect(vm.themeMode, ThemeMode.dark);
      expect(vm.isDarkMode, isTrue);

      vm.toggleTheme();
      expect(vm.themeMode, ThemeMode.light);
      expect(vm.isDarkMode, isFalse);

      vm.dispose();
    });

    test('notifica a los escuchas al cambiar el tema', () {
      final vm = AppViewModel();
      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.toggleTheme();
      vm.toggleTheme();
      expect(notifications, 2);

      // Asignar el mismo modo no debe notificar.
      vm.setThemeMode(vm.themeMode);
      expect(notifications, 2);

      vm.dispose();
    });

    test('permite fijar el modo inicial y el modo oscuro', () {
      final vm = AppViewModel(initialThemeMode: ThemeMode.dark);
      expect(vm.isDarkMode, isTrue);

      vm.setDarkMode(false);
      expect(vm.themeMode, ThemeMode.light);

      vm.setDarkMode(true);
      expect(vm.themeMode, ThemeMode.dark);

      vm.dispose();
    });

    test('no notifica después de dispose', () {
      final vm = AppViewModel();
      vm.dispose();

      expect(vm.isDisposed, isTrue);
      expect(vm.toggleTheme, returnsNormally);
    });
  });
}
