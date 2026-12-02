import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/commerce/commerce_repository.dart';
import 'package:posly/features/pos/viewmodels/pos_customers_view_model.dart';

PosCustomersViewModel _viewModel({
  bool isDemo = true,
  Set<String> permissions = const {},
}) {
  return PosCustomersViewModel(
    repository: CommerceRepository(api: ApiClient(), token: null),
    isDemo: isDemo,
    permissions: permissions,
  );
}

void main() {
  group('PosCustomersViewModel', () {
    test('carga clientes y métodos de pago en modo demo', () async {
      final vm = _viewModel();

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.customers, isNotEmpty);
      expect(vm.methods, isNotEmpty);
      expect(vm.canCreate, isFalse);

      vm.dispose();
    });

    test('filtra clientes por nombre en modo demo', () async {
      final vm = _viewModel();

      await vm.load('maría');

      expect(vm.customers, hasLength(1));
      expect(vm.customers.single.name, contains('María'));
      expect(vm.searchTerm, 'maría');

      vm.dispose();
    });

    test('valida el nombre al crear un cliente', () async {
      final vm = _viewModel();

      final outcome = await vm.createCustomer(fullName: '   ');

      expect(outcome.isSuccess, isFalse);
      expect(outcome.message, 'El nombre es obligatorio.');
      expect(outcome.isWarning, isTrue);

      vm.dispose();
    });

    test('valida el monto antes de abonar', () async {
      final vm = _viewModel();
      await vm.load();

      final outcome = await vm.pay(
        customerId: vm.customers.first.id,
        amount: 'abc',
        paymentMethodId: vm.methods.first.id,
      );

      expect(outcome.isSuccess, isFalse);
      expect(outcome.message, 'Captura un monto válido.');
      expect(outcome.isWarning, isTrue);

      vm.dispose();
    });

    test('evalúa permisos de alta y abonos fuera de demo', () {
      final vm = _viewModel(
        isDemo: false,
        permissions: const {'customers.create'},
      );

      expect(vm.canCreate, isTrue);
      expect(vm.canPay, isFalse);

      final cashier = _viewModel(
        isDemo: false,
        permissions: const {'customers.manage'},
      );
      expect(cashier.canCreate, isFalse);
      expect(cashier.canPay, isTrue);

      vm.dispose();
      cashier.dispose();
    });
  });
}
