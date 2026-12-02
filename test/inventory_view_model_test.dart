import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/inventory/viewmodels/inventory_view_model.dart';

InventoryViewModel _demo({Set<String> permissions = const <String>{}}) {
  return InventoryViewModel(
    api: ApiClient(),
    token: null,
    isDemo: true,
    permissions: permissions,
  );
}

InventoryViewModel _remote(MockClient client) {
  final api = ApiClient(client: client, baseUrl: 'https://posly.test');
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return InventoryViewModel(
    api: api,
    token: 'token-1',
    isDemo: false,
    permissions: const <String>{},
  );
}

Future<void> _settleDebounce() {
  return Future<void>.delayed(
    InventoryViewModel.searchDebounce + const Duration(milliseconds: 50),
  );
}

void main() {
  group('InventoryViewModel', () {
    test('carga existencias, movimientos, conteos y transferencias demo', () async {
      final vm = _demo();
      addTearDown(vm.dispose);

      expect(vm.loading, isTrue);

      await vm.loadAll();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.balances, isNotEmpty);
      expect(vm.movements, isNotEmpty);
      expect(vm.counts.single.number, 'CON-DEMO-001');
      expect(vm.transfers.single.number, 'TR-DEMO-001');
      expect(vm.branches, hasLength(2));
    });

    test('filtra existencias demo por búsqueda con debounce', () async {
      final vm = _demo();
      addTearDown(vm.dispose);
      await vm.loadAll();

      vm.onBalanceSearchChanged('refresco');
      expect(vm.balanceSearch, 'refresco');
      await _settleDebounce();

      expect(vm.balances, hasLength(1));
      expect(vm.balances.single.productId, 'demo-refresco');
    });

    test('filtra existencias demo por bajos y agotados', () async {
      final vm = _demo();
      addTearDown(vm.dispose);
      await vm.loadAll();

      vm.setLowOnly(true);
      await vm.loadBalances();
      expect(vm.lowOnly, isTrue);
      expect(
        vm.balances.every((balance) => balance.isLow),
        isTrue,
      );
      expect(vm.balances, hasLength(2));

      vm.setOutOnly(true);
      await vm.loadBalances();
      expect(vm.outOnly, isTrue);
      expect(vm.balances, hasLength(1));
      expect(vm.balances.single.productId, 'demo-refresco');

      vm.setLowOnly(false);
      vm.setOutOnly(false);
      await vm.loadBalances();
      expect(vm.balances, hasLength(4));
    });

    test('filtra movimientos demo por producto', () async {
      final vm = _demo();
      addTearDown(vm.dispose);
      await vm.loadAll();

      vm.onMovementSearchChanged('arroz');
      await _settleDebounce();

      expect(vm.movements, hasLength(1));
      expect(vm.movements.single.productName, 'Arroz 1 kg');
    });

    test('calcula permisos de inventario fuera de demo', () {
      final vm = _demo(
        permissions: const <String>{'inventory.adjust', 'inventory.count'},
      );
      addTearDown(vm.dispose);

      // permissions solo aplica fuera de demo.
      expect(vm.canAdjust, isFalse);
      expect(vm.canCount, isFalse);

      final remote = InventoryViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const <String>{'inventory.adjust', 'inventory.count'},
      );
      addTearDown(remote.dispose);

      expect(remote.canAdjust, isTrue);
      expect(remote.canCount, isTrue);
      expect(remote.canWaste, isFalse);
      expect(remote.canTransfer, isFalse);
    });

    test('permisos vacíos no bloquean la UI', () {
      final vm = InventoryViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const <String>{},
      );
      addTearDown(vm.dispose);

      expect(vm.canAdjust, isTrue);
      expect(vm.canWaste, isTrue);
      expect(vm.canCount, isTrue);
      expect(vm.canTransfer, isTrue);
    });

    test('expone el error de carga principal', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'Servidor no disponible'}),
          500,
        );
      });
      final vm = _remote(client);
      addTearDown(vm.dispose);

      await vm.loadAll();

      expect(vm.loading, isFalse);
      expect(vm.error, 'Servidor no disponible');
    });

    test('un ajuste fallido se reporta en actionError', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'No se pudo ajustar'}),
          422,
        );
      });
      final vm = _remote(client);
      addTearDown(vm.dispose);

      final saved = await vm.adjust(
        productId: 'p1',
        direction: 'in',
        quantity: '2',
        reason: 'Conteo',
      );

      expect(saved, isFalse);
      expect(vm.actionError, 'No se pudo ajustar');
      expect(vm.error, isNull);
    });

    test('ajuste exitoso recarga existencias y movimientos', () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'POST') {
          return http.Response(jsonEncode({'data': <String, dynamic>{}}), 201);
        }
        return http.Response(jsonEncode({'data': <dynamic>[]}), 200);
      });
      final vm = _remote(client);
      addTearDown(vm.dispose);

      final saved = await vm.adjust(
        productId: 'p1',
        direction: 'out',
        quantity: '1',
        reason: 'Producto dañado',
      );

      expect(saved, isTrue);
      expect(vm.actionError, isNull);
      expect(
        calls,
        [
          'POST /api/v1/inventory/adjustments',
          'GET /api/v1/inventory',
          'GET /api/v1/inventory/movements',
        ],
      );
    });

    test('el selector de productos filtra demo con debounce', () async {
      final vm = _demo();
      addTearDown(vm.dispose);

      await vm.searchProducts();
      expect(vm.productsLoading, isFalse);
      final total = vm.products.length;
      expect(total, greaterThan(0));

      vm.onProductSearchChanged('refresco');
      await Future<void>.delayed(
        InventoryViewModel.productSearchDebounce +
            const Duration(milliseconds: 50),
      );

      expect(vm.productSearch, 'refresco');
      expect(vm.products, isNotEmpty);
      expect(
        vm.products.every(
          (product) => product.name.toLowerCase().contains('refresco'),
        ),
        isTrue,
      );
      expect(vm.products.length, lessThan(total));
    });
  });
}
