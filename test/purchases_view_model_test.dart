import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/commerce/commerce_repository.dart';
import 'package:posly/features/purchasing/purchasing_repository.dart';
import 'package:posly/features/purchasing/viewmodels/purchases_view_model.dart';

({PurchasingRepository purchasing, CommerceRepository commerce})
_repositories({http.Client? client}) {
  final api = ApiClient(
    client:
        client ??
        MockClient((_) async => http.Response('{"data": []}', 200)),
    baseUrl: 'https://posly.test',
  );
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return (
    purchasing: PurchasingRepository(api: api, token: 'token-1'),
    commerce: CommerceRepository(api: api, token: 'token-1'),
  );
}

PurchasesViewModel _viewModel({
  bool isDemo = true,
  Set<String> permissions = const <String>{},
  http.Client? client,
}) {
  final repositories = _repositories(client: client);
  return PurchasesViewModel(
    repository: repositories.purchasing,
    commerce: repositories.commerce,
    isDemo: isDemo,
    permissions: permissions,
  );
}

void main() {
  group('PurchasesViewModel', () {
    test('carga compras, proveedores y métodos demo', () async {
      final vm = _viewModel();

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.purchases, hasLength(1));
      expect(vm.suppliers, hasLength(2));
      expect(vm.methods, hasLength(1));
      expect(vm.purchases.single.number, 'C-DEMO-001');

      vm.dispose();
    });

    test('en demo no permite crear ni pagar compras', () async {
      final vm = _viewModel(
        permissions: const <String>{'purchases.create'},
      );
      await vm.load();

      expect(vm.canCreate, isFalse);
      expect(
        await vm.createPurchase(
          supplierId: 'demo-supplier-1',
          items: const <Map<String, Object?>>[],
          condition: 'cash',
        ),
        isNull,
      );
      expect(await vm.openPurchase('demo-purchase-1'), isFalse);
      expect(vm.purchaseDetail, isNull);

      vm.dispose();
    });

    test('fuera de demo evalúa el permiso de crear compras', () {
      final allowed = _viewModel(
        isDemo: false,
        permissions: const <String>{'purchases.create'},
      );
      final denied = _viewModel(
        isDemo: false,
        permissions: const <String>{'other.permission'},
      );

      expect(allowed.canCreate, isTrue);
      expect(denied.canCreate, isFalse);

      allowed.dispose();
      denied.dispose();
    });

    test('expone el error de la API al cargar', () async {
      final vm = _viewModel(
        isDemo: false,
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'No se pudieron cargar las compras'}),
            500,
          ),
        ),
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, 'No se pudieron cargar las compras');
      expect(vm.purchases, isEmpty);
      expect(vm.suppliers, isEmpty);

      vm.dispose();
    });

    test('canPayDetail exige crédito pendiente y permiso', () async {
      final vm = _viewModel(
        isDemo: false,
        permissions: const <String>{'purchases.create'},
        client: MockClient((request) async {
          if (request.url.path.endsWith('/purchases/p1')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'purchase': {
                    'id': 'p1',
                    'purchase_number': 'C-001',
                    'supplier_name': 'Proveedor',
                    'payment_condition': 'credit',
                    'payment_status': 'pending',
                    'total': '100.00',
                  },
                  'lines': [],
                },
              }),
              200,
            );
          }
          return http.Response('{"data": []}', 200);
        }),
      );

      expect(await vm.openPurchase('p1'), isTrue);
      expect(vm.purchaseDetail?.summary.number, 'C-001');
      expect(vm.canPayDetail, isTrue);

      vm.dispose();
    });
  });
}
