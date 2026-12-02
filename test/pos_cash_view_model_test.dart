import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/commerce/commerce_repository.dart';
import 'package:posly/features/pos/viewmodels/pos_cash_view_model.dart';

PosCashViewModel _viewModel({
  bool isDemo = true,
  Set<String> permissions = const {},
}) {
  return PosCashViewModel(
    repository: CommerceRepository(api: ApiClient(), token: null),
    isDemo: isDemo,
    permissions: permissions,
  );
}

void main() {
  group('PosCashViewModel', () {
    test('carga el estado vacío en modo demo', () async {
      final vm = _viewModel();

      await vm.reload();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.session.isOpen, isFalse);
      expect(vm.registers, isEmpty);
      expect(vm.movements, isEmpty);
      expect(vm.isDemo, isTrue);

      vm.dispose();
    });

    test('valida el fondo inicial antes de abrir caja', () async {
      final vm = _viewModel();

      final invalid = await vm.openSession('');

      expect(invalid.isSuccess, isFalse);
      expect(invalid.message, 'Captura un fondo inicial válido.');
      expect(invalid.isWarning, isTrue);

      final missingRegister = await vm.openSession('100');
      expect(missingRegister.isSuccess, isFalse);
      expect(missingRegister.message, contains('Selecciona una caja'));

      vm.dispose();
    });

    test('valida monto y motivo de los movimientos', () async {
      final vm = _viewModel();

      final invalid = await vm.addMovement(
        type: 'cash_in',
        amount: '',
        reason: '',
      );

      expect(invalid.isSuccess, isFalse);
      expect(invalid.message, 'Captura monto y motivo válidos.');

      vm.dispose();
    });

    test('valida el efectivo contado al cerrar', () async {
      final vm = _viewModel();

      final invalid = await vm.closeSession(countedAmount: 'abc', notes: '');

      expect(invalid.isSuccess, isFalse);
      expect(invalid.message, 'Captura el efectivo contado.');

      vm.dispose();
    });

    test('evalúa permisos de caja fuera de demo', () {
      final vm = _viewModel(
        isDemo: false,
        permissions: const {'cash.open', 'cash.movements'},
      );

      expect(vm.canOpen, isTrue);
      expect(vm.canAddMovement, isTrue);
      expect(vm.canClose, isFalse);
      expect(vm.canWrite('cash.close'), isFalse);

      vm.dispose();
    });

    test('en demo no permite escribir en caja', () {
      final vm = _viewModel(
        permissions: const {'cash.open', 'cash.movements', 'cash.close'},
      );

      expect(vm.canOpen, isFalse);
      expect(vm.canAddMovement, isFalse);
      expect(vm.canClose, isFalse);

      vm.dispose();
    });
  });
}
