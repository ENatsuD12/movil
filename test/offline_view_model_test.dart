import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/offline/offline_demo_data.dart';
import 'package:posly/features/offline/viewmodels/offline_view_model.dart';

void main() {
  group('OfflineViewModel', () {
    test('carga operaciones, asignación y dispositivo en demo', () async {
      final vm = OfflineViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{'inventory.adjust', 'sales.create'},
      );

      await vm.refresh();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.operations, isNotEmpty);
      expect(vm.conflicts, isNotEmpty);
      expect(vm.allocation?.isActive, isTrue);
      expect(vm.device?.id, 'demo-device');
      expect(vm.hasSync, isFalse);
      expect(vm.online, isFalse);

      vm.dispose();
    });

    test('en demo no habilita acciones aunque haya permisos', () async {
      final vm = OfflineViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{'inventory.adjust', 'sales.create'},
      );

      expect(vm.canAdjust, isFalse);
      expect(vm.canSell, isFalse);
      expect(vm.canSyncNow, isFalse);

      vm.dispose();
    });

    test('sin servicio de sincronización reporta el error', () async {
      final vm = OfflineViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const <String>{},
      );

      await vm.refresh();

      expect(vm.loading, isFalse);
      expect(vm.error, 'La sincronización no está inicializada.');
      expect(vm.operations, isEmpty);
      expect(vm.canSyncNow, isFalse);

      vm.dispose();
    });

    test('evalúa permisos fuera de demo', () {
      final vm = OfflineViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const <String>{'inventory.adjust'},
      );

      expect(vm.canAdjust, isTrue);
      expect(vm.canSell, isFalse);

      vm.dispose();
    });

    test('busca productos demo para la asignación', () async {
      final vm = OfflineViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      final results = await vm.searchProducts('leche');

      expect(results, isNotEmpty);
      expect(
        results.every(
          (product) => product.name.toLowerCase().contains('leche'),
        ),
        isTrue,
      );

      vm.dispose();
    });

    test('no resuelve conflictos sin permiso de venta', () async {
      final vm = OfflineViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const <String>{'inventory.adjust'},
      );

      final resolved = await vm.resolveConflict(
        demoOfflineConflicts.first,
        resolution: 'use_server',
      );

      expect(resolved, isFalse);

      vm.dispose();
    });
  });
}
