import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/commerce/commerce_models.dart';
import 'package:posly/features/commerce/commerce_repository.dart';
import 'package:posly/features/pos/viewmodels/pos_history_view_model.dart';

PosHistoryViewModel _viewModel({
  bool isDemo = true,
  Set<String> permissions = const {},
}) {
  return PosHistoryViewModel(
    repository: CommerceRepository(api: ApiClient(), token: null),
    isDemo: isDemo,
    permissions: permissions,
  );
}

const _confirmedSummary = SaleSummary(
  id: 'sale-1',
  number: 'V-1',
  total: 100,
  status: 'confirmed',
);

const _detail = SaleDetail(summary: _confirmedSummary, items: []);

void main() {
  group('PosHistoryViewModel', () {
    test('carga el historial demo', () async {
      final vm = _viewModel();

      await vm.reload();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.sales, isNotEmpty);
      expect(vm.sales.first.number, isNotEmpty);

      vm.dispose();
    });

    test('evalúa permisos de cancelar y devolver', () {
      final vm = _viewModel(isDemo: false, permissions: const {'sales.cancel'});

      expect(vm.canCancel(_detail), isTrue);
      expect(vm.canReturn(_detail), isFalse);

      final refund = _viewModel(
        isDemo: false,
        permissions: const {'sales.refund'},
      );
      expect(refund.canReturn(_detail), isTrue);
      expect(refund.canCancel(_detail), isFalse);

      vm.dispose();
      refund.dispose();
    });

    test('no permite cancelar con un motivo corto', () async {
      final vm = _viewModel();

      final outcome = await vm.cancelSale(saleId: 'sale-1', reason: 'corto');

      expect(outcome.isSuccess, isFalse);
      expect(outcome.message, 'El motivo debe tener al menos 10 caracteres.');
      expect(outcome.isWarning, isTrue);

      vm.dispose();
    });

    test('no permite devolver sin cantidades ni motivo', () async {
      final vm = _viewModel();

      final outcome = await vm.returnSale(
        saleId: 'sale-1',
        quantities: const {'item-1': '0'},
        reason: '',
      );

      expect(outcome.isSuccess, isFalse);
      expect(
        outcome.message,
        'Captura al menos una cantidad y un motivo válido.',
      );

      vm.dispose();
    });
  });
}
