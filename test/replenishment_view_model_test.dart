import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/purchasing/purchasing_repository.dart';
import 'package:posly/features/purchasing/viewmodels/replenishment_view_model.dart';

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

ReplenishmentViewModel _viewModel({
  bool isDemo = true,
  Set<String> permissions = const <String>{},
  PurchasingRepository? repository,
}) {
  return ReplenishmentViewModel(
    repository: repository ?? _repository(),
    isDemo: isDemo,
    permissions: permissions,
  );
}

void main() {
  group('ReplenishmentViewModel', () {
    test('carga faltantes y listas demo', () async {
      final vm = _viewModel();

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.missing, hasLength(2));
      expect(vm.lists, hasLength(1));
      expect(vm.lists.single.number, 'LC-DEMO-001');

      vm.dispose();
    });

    test('abre una lista demo con sus ítems de ejemplo', () async {
      final vm = _viewModel();
      await vm.load();

      expect(await vm.openList(vm.lists.single), isTrue);
      expect(vm.listDetail?.summary.number, 'LC-DEMO-001');
      expect(vm.listDetail?.items, hasLength(2));
      expect(vm.canDecide, isFalse);

      vm.dispose();
    });

    test('en demo no genera recomendaciones ni decide ítems', () async {
      final vm = _viewModel(
        permissions: const <String>{'purchases.create'},
      );
      await vm.load();
      await vm.openList(vm.lists.single);

      expect(vm.canGenerate, isFalse);
      expect(
        await vm.generate(analysisDays: 30, coverageDays: 7),
        isNull,
      );
      expect(
        await vm.decideItem(vm.listDetail!.items.first, 'accepted'),
        isFalse,
      );

      vm.dispose();
    });

    test('fuera de demo evalúa el permiso de reposición', () {
      final allowed = _viewModel(
        isDemo: false,
        permissions: const <String>{'purchases.create'},
      );
      final denied = _viewModel(
        isDemo: false,
        permissions: const <String>{'other.permission'},
      );

      expect(allowed.canGenerate, isTrue);
      expect(allowed.canDecide, isTrue);
      expect(denied.canGenerate, isFalse);
      expect(denied.canDecide, isFalse);

      allowed.dispose();
      denied.dispose();
    });

    test('expone el error de la API al cargar', () async {
      final vm = _viewModel(
        isDemo: false,
        repository: _repository(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'message': 'No se pudo cargar la reposición'}),
              500,
            ),
          ),
        ),
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, 'No se pudo cargar la reposición');
      expect(vm.missing, isEmpty);
      expect(vm.lists, isEmpty);

      vm.dispose();
    });
  });
}
