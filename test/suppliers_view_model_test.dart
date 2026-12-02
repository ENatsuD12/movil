import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/purchasing/purchasing_models.dart';
import 'package:posly/features/purchasing/purchasing_repository.dart';
import 'package:posly/features/purchasing/viewmodels/suppliers_view_model.dart';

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

SuppliersViewModel _viewModel({
  bool isDemo = true,
  Set<String> permissions = const <String>{},
  PurchasingRepository? repository,
}) {
  return SuppliersViewModel(
    repository: repository ?? _repository(),
    isDemo: isDemo,
    permissions: permissions,
  );
}

void main() {
  group('SuppliersViewModel', () {
    test('carga proveedores demo y filtra por búsqueda', () async {
      final vm = _viewModel();

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.suppliers, hasLength(2));

      await vm.load('lácteos');

      expect(vm.suppliers, hasLength(1));
      expect(vm.suppliers.single.tradeName, 'Lácteos Central');
      expect(vm.search, 'lácteos');

      vm.dispose();
    });

    test('en demo nunca permite administrar proveedores', () {
      final vm = _viewModel(
        permissions: const <String>{'suppliers.manage'},
      );

      expect(vm.canManage, isFalse);

      vm.dispose();
    });

    test('fuera de demo evalúa el permiso de administración', () {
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
              jsonEncode({'message': 'Sin conexión con proveedores'}),
              500,
            ),
          ),
        ),
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, 'Sin conexión con proveedores');
      expect(vm.suppliers, isEmpty);

      vm.dispose();
    });

    test('no guarda en demo aunque se invoque directamente', () async {
      final vm = _viewModel();

      final saved = await vm.save(
        draft: const SupplierDraft(tradeName: 'Nuevo proveedor'),
      );

      expect(saved, isFalse);

      vm.dispose();
    });
  });
}
