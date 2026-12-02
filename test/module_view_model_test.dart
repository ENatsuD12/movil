import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/modules/viewmodels/module_view_model.dart';
import 'package:posly/features/shell/posly_modules.dart';

PoslyModule _moduleWithPath(String path) => poslyModules.firstWhere(
  (module) => module.endpoints.any((endpoint) => endpoint.path == path),
);

void main() {
  group('ModuleViewModel', () {
    test('carga filas demo del primer endpoint visible', () async {
      final vm = ModuleViewModel(
        module: _moduleWithPath('products'),
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      expect(vm.hasAccess, isTrue);
      expect(vm.endpoint.path, 'products');

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.rows, hasLength(3));

      vm.dispose();
    });

    test('respeta permisos al elegir endpoint visible', () async {
      final vm = ModuleViewModel(
        module: _moduleWithPath('inventory'),
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const {'inventory.movements.view'},
      );

      expect(vm.visibleEndpoints.map((endpoint) => endpoint.path), [
        'inventory/movements',
      ]);
      expect(vm.endpoint.path, 'inventory/movements');

      await vm.load();

      expect(vm.rows, hasLength(2));

      vm.dispose();
    });

    test('sin permisos no consulta la API y queda sin filas', () async {
      final vm = ModuleViewModel(
        module: _moduleWithPath('products'),
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'otro.permiso'},
      );

      expect(vm.hasAccess, isFalse);

      await vm.load();

      expect(vm.rows, isEmpty);
      expect(vm.error, isNull);
      expect(vm.loading, isFalse);

      vm.dispose();
    });

    test('selecciona otro endpoint y recarga', () async {
      final module = _moduleWithPath('inventory');
      final vm = ModuleViewModel(
        module: module,
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      await vm.load();
      expect(vm.rows, hasLength(3));

      await vm.selectEndpoint(module.endpoints[1]);

      expect(vm.endpoint.path, 'inventory/movements');
      expect(vm.rows, hasLength(2));

      vm.dispose();
    });

    test('expone el error de la API', () async {
      final client = MockClient(
        (_) async =>
            http.Response(jsonEncode({'message': 'No autorizado'}), 403),
      );
      final vm = ModuleViewModel(
        module: _moduleWithPath('sales'),
        api: ApiClient(client: client, baseUrl: 'https://posly.test'),
        token: null,
        isDemo: false,
        permissions: const {'sales.view'},
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, 'No autorizado');
      expect(vm.rows, isEmpty);

      vm.dispose();
    });

    test('normaliza respuestas envueltas en data', () {
      final vm = ModuleViewModel(
        module: _moduleWithPath('products'),
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      final rows = vm.extractRows({
        'data': [
          {'nombre': 'Uno'},
          'texto',
        ],
      });

      expect(rows, hasLength(2));
      expect(rows.first['nombre'], 'Uno');
      expect(rows.last['registro'], 'texto');

      vm.dispose();
    });

    test('sincroniza permisos y cambia de endpoint', () async {
      final vm = ModuleViewModel(
        module: _moduleWithPath('inventory'),
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const {'inventory.view'},
      );

      await vm.load();
      expect(vm.endpoint.path, 'inventory');
      expect(vm.rows, hasLength(3));

      await vm.syncPermissions(const {'inventory.movements.view'});

      expect(vm.endpoint.path, 'inventory/movements');
      expect(vm.rows, hasLength(2));

      vm.dispose();
    });
  });
}
