import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/dashboard/viewmodels/dashboard_view_model.dart';

void main() {
  group('DashboardViewModel', () {
    test('carga métricas demo y ventas recientes', () async {
      final vm = DashboardViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.metrics, hasLength(4));
      expect(vm.metrics.first.label, 'Ventas de hoy');
      expect(vm.metrics.first.value, '\$8,450.00');
      expect(vm.recentSales, isNotEmpty);
      expect(vm.canSeeIndicators, isTrue);

      vm.dispose();
    });

    test('extrae métricas de las secciones del backend', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/dashboard');
        return http.Response(
          jsonEncode({
            'data': {
              'today': {'sales_total': '120.50', 'sales_count': 4},
              'month': {'sales_total': '3400.00'},
              'inventory': {'items': 80, 'low_stock': 3, 'out_of_stock': 1},
              'cash': {'open': true},
            },
          }),
          200,
        );
      });
      final vm = DashboardViewModel(
        api: ApiClient(client: client, baseUrl: 'https://posly.test'),
        token: 'token-1',
        isDemo: false,
        permissions: const {'reports.view'},
      );

      await vm.load();

      expect(vm.error, isNull);
      expect(
        vm.metrics.map((metric) => metric.label),
        containsAll(<String>[
          'Ventas de hoy',
          'Tickets de hoy',
          'Ventas del mes',
          'Productos',
          'Bajo stock',
          'Agotados',
          'Caja',
        ]),
      );
      expect(vm.metrics.first.value, '\$120.50');
      expect(vm.metrics.last.value, 'Abierta');

      vm.dispose();
    });

    test('sin reports.view no consulta la API y oculta indicadores', () async {
      final vm = DashboardViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'inventory.view'},
      );

      expect(vm.canSeeIndicators, isFalse);

      await vm.load();

      expect(vm.metrics, isEmpty);
      expect(vm.error, isNull);
      expect(vm.loading, isFalse);

      vm.dispose();
    });

    test('expone el error de la API', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Servicio no disponible'}),
          503,
        ),
      );
      final vm = DashboardViewModel(
        api: ApiClient(client: client, baseUrl: 'https://posly.test'),
        token: null,
        isDemo: false,
        permissions: const {'reports.view'},
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, 'Servicio no disponible');
      expect(vm.metrics, isEmpty);

      vm.dispose();
    });

    test('calcula acceso a ventas según los módulos visibles', () {
      final allowed = DashboardViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'sales.view'},
        visibleModuleIndices: const [0, 4],
      );
      final denied = DashboardViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'sales.view'},
        visibleModuleIndices: const [4],
      );

      expect(allowed.salesPageIndex, 1);
      expect(allowed.canOpenSales, isTrue);
      expect(allowed.visibleIndices, const [0, 4]);
      expect(denied.canOpenSales, isFalse);

      allowed.dispose();
      denied.dispose();
    });
  });
}
