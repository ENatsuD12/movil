import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/reports/viewmodels/reports_view_model.dart';

void main() {
  group('ReportsViewModel', () {
    test('en demo expone las seis pestañas y carga cada una', () async {
      final vm = ReportsViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      expect(vm.canFinancial, isTrue);
      expect(vm.tabs, hasLength(6));

      await vm.loadSummary();
      await vm.loadProducts();
      await vm.loadInventory();
      await vm.loadCash();
      await vm.loadReceivables();
      await vm.loadPurchases();

      expect(vm.summary, isNotNull);
      expect(vm.products, isNotEmpty);
      expect(vm.inventory, isNotNull);
      expect(vm.cash, isNotNull);
      expect(vm.receivables, isNotNull);
      expect(vm.purchases, isNotNull);

      for (final tab in vm.tabs) {
        expect(vm.isLoading(tab), isFalse);
        expect(vm.errorFor(tab), isNull);
      }

      vm.dispose();
    });

    test('sin permiso financiero solo deja productos e inventario', () {
      final vm = ReportsViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'reports.products'},
      );

      expect(vm.canFinancial, isFalse);
      expect(vm.tabs, equals(const [ReportTab.products, ReportTab.inventory]));

      vm.dispose();
    });

    test('con permiso financiero habilita todas las pestañas', () {
      final vm = ReportsViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'reports.financial'},
      );

      expect(vm.canFinancial, isTrue);
      expect(vm.tabs, hasLength(6));

      vm.dispose();
    });

    test(
      'cambiar el rango actualiza etiqueta, clave e invalida datos',
      () async {
        final vm = ReportsViewModel(
          api: ApiClient(),
          token: null,
          isDemo: true,
          permissions: const <String>{},
        );

        await vm.loadSummary();
        expect(vm.summary, isNotNull);

        vm.setRange(DateTime(2024, 1, 2), DateTime(2024, 1, 5));

        expect(vm.from, DateTime(2024, 1, 2));
        expect(vm.to, DateTime(2024, 1, 5));
        expect(vm.rangeKey, '2024-1-2-2024-1-5');
        expect(vm.rangeLabel, '02/01/2024 — 05/01/2024');
        expect(vm.isToday, isFalse);
        expect(vm.summary, isNull);
        expect(vm.products, isEmpty);

        vm.dispose();
      },
    );

    test(
      'reporta el error de la pestaña cuando la API no está configurada',
      () async {
        final vm = ReportsViewModel(
          api: ApiClient(),
          token: null,
          isDemo: false,
          permissions: const <String>{},
        );

        await vm.loadSummary();

        expect(vm.isLoading(ReportTab.summary), isFalse);
        expect(vm.errorFor(ReportTab.summary), isNotNull);
        expect(vm.summary, isNull);

        vm.dispose();
      },
    );
  });
}
