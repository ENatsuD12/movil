import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/shell/posly_modules.dart';

/// Rutas GET permitidas para la app móvil.
const _verifiedGetPaths = <String>{
  'products',
  'inventory',
  'inventory/movements',
  'sales',
  'customers',
  'suppliers',
  'supplier-visits',
  'purchases',
  'purchase-lists',
  'purchase-recommendations/missing',
  'online-orders',
  'reports/inventory',
  'reports/products',
};

void main() {
  group('poslyModules', () {
    test('solo incluye módulos y rutas asignados a móvil', () {
      for (final module in poslyModules) {
        for (final endpoint in module.endpoints) {
          expect(
            _verifiedGetPaths,
            contains(endpoint.path),
            reason:
                'El módulo "${module.title}" usa "${endpoint.path}", que no '
                'pertenece al alcance móvil.',
          );
        }
      }
    });

    test('no hay títulos ni rutas duplicadas', () {
      final titles = poslyModules.map((module) => module.title).toList();
      final paths = [
        for (final module in poslyModules)
          for (final endpoint in module.endpoints) endpoint.path,
      ];

      expect(titles.toSet().length, titles.length);
      expect(paths.toSet().length, paths.length);
    });

    test('cada módulo tiene al menos un endpoint', () {
      for (final module in poslyModules) {
        expect(module.endpoints, isNotEmpty);
      }
    });

    test('canView y visibleEndpoints respetan los permisos', () {
      final products = poslyModules.firstWhere(
        (module) => module.title == 'Productos',
      );

      expect(products.canView(const <String>{}), isTrue);
      expect(products.canView({'catalog.products.view'}), isTrue);
      expect(products.canView({'sales.view'}), isFalse);
      expect(products.visibleEndpoints({'sales.view'}), isEmpty);
      expect(
        products.visibleEndpoints(const <String>{}).length,
        products.endpoints.length,
      );
    });

    test('un módulo con varios permisos muestra solo los permitidos', () {
      final inventory = poslyModules.firstWhere(
        (module) => module.title == 'Inventario',
      );
      final visible = inventory.visibleEndpoints({'inventory.view'});

      expect(visible.map((endpoint) => endpoint.path), ['inventory']);
      expect(inventory.canView({'inventory.view'}), isTrue);
    });

    test('moduleIndexForPath encuentra el módulo de una ruta', () {
      expect(moduleIndexForPath('sales'), 0);
      expect(moduleIndexForPath('online-orders'), 1);
      expect(moduleIndexForPath('inventory'), 4);
      expect(moduleIndexForPath('cash/sessions/current'), isNull);
      expect(moduleIndexForPath('no-existe'), isNull);
    });
  });
}
