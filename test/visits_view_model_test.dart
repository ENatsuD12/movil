import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/purchasing/purchasing_repository.dart';
import 'package:posly/features/purchasing/viewmodels/visits_view_model.dart';

PurchasingRepository _repository({http.Client? client}) {
  final api = ApiClient(
    client:
        client ??
        MockClient((_) async => http.Response('{"data": []}', 200)),
    baseUrl: 'https://posly.test',
  );
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return PurchasingRepository(api: api, token: 'token-1');
}

VisitsViewModel _viewModel({
  bool isDemo = true,
  Set<String> permissions = const <String>{},
  PurchasingRepository? repository,
}) {
  return VisitsViewModel(
    repository: repository ?? _repository(),
    isDemo: isDemo,
    permissions: permissions,
  );
}

void main() {
  group('VisitsViewModel', () {
    test('carga visitas, ofertas y proveedores demo', () async {
      final vm = _viewModel();

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.visits, hasLength(1));
      expect(vm.offers, hasLength(1));
      expect(vm.suppliers, hasLength(2));
      expect(vm.visits.single.supplierName, 'Distribuidora del Norte');
      expect(vm.offers.single.productName, 'Leche entera 1 L');

      vm.dispose();
    });

    test('en demo no permite administrar visitas ni ofertas', () async {
      final vm = _viewModel(
        permissions: const <String>{'suppliers.manage'},
      );
      await vm.load();

      expect(vm.canManage, isFalse);
      expect(await vm.createVisit(supplierId: 'demo-supplier-1'), isFalse);
      expect(
        await vm.decideOffer(vm.offers.single, true),
        isFalse,
      );

      vm.dispose();
    });

    test('evalúa el permiso de administración fuera de demo', () {
      final allowed = _viewModel(
        isDemo: false,
        permissions: const <String>{'suppliers.manage'},
      );
      final denied = _viewModel(
        isDemo: false,
        permissions: const <String>{'other.permission'},
      );

      expect(allowed.canManage, isTrue);
      expect(denied.canManage, isFalse);

      allowed.dispose();
      denied.dispose();
    });

    test('expone el error de la API al cargar', () async {
      final vm = _viewModel(
        isDemo: false,
        repository: _repository(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'message': 'No se pudieron cargar las visitas'}),
              500,
            ),
          ),
        ),
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, 'No se pudieron cargar las visitas');
      expect(vm.visits, isEmpty);
      expect(vm.offers, isEmpty);

      vm.dispose();
    });

    test('openVisit no consulta la API en demo', () async {
      final vm = _viewModel();
      await vm.load();

      expect(await vm.openVisit('demo-visit-1'), isFalse);
      expect(vm.visitDetail, isNull);

      vm.dispose();
    });
  });
}
