import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/orders/viewmodels/orders_view_model.dart';

void main() {
  group('OrdersViewModel', () {
    test('carga pedidos, métodos de pago y conciliación en demo', () async {
      final vm = OrdersViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.orders, hasLength(2));
      expect(vm.methods, isNotEmpty);
      expect(vm.reconciliation, isNotEmpty);
      expect(vm.pendingCount, 1);
      expect(vm.readyCount, 1);
      expect(vm.reviewCount, 1);

      vm.dispose();
    });

    test('filtra pedidos por estado en demo', () async {
      final vm = OrdersViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      await vm.setStatusFilter('pending_approval');

      expect(vm.statusFilter, 'pending_approval');
      expect(vm.orders, hasLength(1));
      expect(vm.orders.single.status, 'pending_approval');
      expect(vm.pendingCount, 1);
      expect(vm.readyCount, 0);

      await vm.setStatusFilter(null);
      expect(vm.orders, hasLength(2));

      vm.dispose();
    });

    test('abre el detalle y pagos demo sin permiso de gestión', () async {
      final vm = OrdersViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const {'sales.create'},
      );

      await vm.load();
      final opened = await vm.openOrder('demo-order-1');

      expect(opened, isTrue);
      expect(vm.detail?.summary.id, 'demo-order-1');
      expect(vm.detail?.items, isNotEmpty);
      expect(vm.payments.paidTotal, 0);
      expect(vm.canManage, isFalse);
      expect(vm.canRegisterPayment, isFalse);

      // Las transiciones no tocan la red en modo demo.
      expect(await vm.approve(), isFalse);
      expect(vm.error, isNull);

      vm.dispose();
    });

    test('evalúa permisos de gestión y pago fuera de demo', () {
      final vm = OrdersViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'sales.create'},
      );

      expect(vm.canManage, isTrue);
      expect(vm.canRegisterPayment, isFalse);

      final noPermissions = OrdersViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const <String>{},
      );

      // Permisos vacíos: la UI deja pasar y el backend es la autoridad.
      expect(noPermissions.canManage, isTrue);

      vm.dispose();
      noPermissions.dispose();
    });

    test(
      'reporta el error de carga cuando la API no está configurada',
      () async {
        final vm = OrdersViewModel(
          api: ApiClient(),
          token: null,
          isDemo: false,
          permissions: const <String>{},
        );

        await vm.load();

        expect(vm.loading, isFalse);
        expect(vm.error, isNotNull);
        expect(vm.orders, isEmpty);

        vm.dispose();
      },
    );
  });
}
