import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/shell/posly_modules.dart';

/// Rutas GET globales verificadas en el Reporte Técnico Integral
/// (174 endpoints v1). Si un módulo usa una ruta fuera de esta lista,
/// volvería a fallar con 404 en producción.
const _verifiedGetPaths = <String>{
  'products',
  'categories',
  'price-lists',
  'tax-profiles',
  'inventory',
  'inventory/movements',
  'sales',
  'payment-methods',
  'cash/sessions/current',
  'cash/movements',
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
    test('todos los endpoints existen en la API v1 verificada', () {
      for (final module in poslyModules) {
        for (final endpoint in module.endpoints) {
          expect(
            _verifiedGetPaths,
            contains(endpoint.path),
            reason:
                'El módulo "${module.title}" usa "${endpoint.path}", que no '
                'aparece en el reporte de rutas.',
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
  });
}
