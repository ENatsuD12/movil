import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/commerce/commerce_models.dart';
import 'package:posly/features/commerce/commerce_repository.dart';
import 'package:posly/features/pos/viewmodels/pos_sale_view_model.dart';

PosSaleViewModel _demoViewModel({Set<String> permissions = const {}}) {
  return PosSaleViewModel(
    repository: CommerceRepository(api: ApiClient(), token: null),
    isDemo: true,
    permissions: permissions,
  );
}

void main() {
  group('PosSaleViewModel', () {
    test('carga catálogo, métodos y clientes en modo demo', () async {
      final vm = _demoViewModel();

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.products, isNotEmpty);
      expect(vm.methods, isNotEmpty);
      expect(vm.customers, isNotEmpty);
      expect(vm.paymentMethodId, vm.methods.first.id);
      expect(vm.cart, isEmpty);
      expect(vm.canSell, isTrue);

      vm.dispose();
    });

    test('agrega productos al carrito y calcula totales', () {
      final vm = _demoViewModel();
      final product = const ProductOption(
        id: 'p1',
        name: 'Producto',
        price: 10,
        stock: 5,
        taxRate: 0.16,
      );

      expect(vm.addProduct(product), isNull);
      expect(vm.cart, hasLength(1));
      expect(vm.subtotal, 10);
      expect(vm.estimatedTotal, closeTo(11.6, 0.0001));
      expect(vm.estimatedTax, closeTo(1.6, 0.0001));

      expect(vm.addProduct(product), isNull);
      expect(vm.cart.single.quantity, 2);

      expect(vm.changeQuantity(vm.cart.single, -1), isNull);
      expect(vm.cart.single.quantity, 1);

      vm.changeQuantity(vm.cart.single, -1);
      expect(vm.cart, isEmpty);

      vm.dispose();
    });

    test('respeta la existencia al agregar y ajustar cantidades', () {
      final vm = _demoViewModel();
      const product = ProductOption(
        id: 'p2',
        name: 'Único',
        price: 12,
        stock: 1,
      );

      expect(vm.addProduct(product), isNull);
      expect(vm.addProduct(product), contains('existencia suficiente'));
      expect(vm.cart.single.quantity, 1);

      expect(vm.changeQuantity(vm.cart.single, 1), contains('Solo hay'));
      expect(vm.cart.single.quantity, 1);

      vm.dispose();
    });

    test('cobra en demo y limpia el carrito', () async {
      final vm = _demoViewModel();
      await vm.load();
      vm.addProduct(vm.products.first);
      final total = vm.estimatedTotal;

      final outcome = await vm.checkout(receivedText: '');

      expect(outcome.isSuccess, isTrue);
      expect(outcome.value!.saleNumber, 'V-DEMO');
      expect(outcome.value!.total, closeTo(total, 0.0001));
      expect(vm.cart, isEmpty);
      expect(vm.submitting, isFalse);

      vm.dispose();
    });

    test('valida carrito vacío al cobrar', () async {
      final vm = _demoViewModel();
      await vm.load();

      final outcome = await vm.checkout(receivedText: '');

      expect(outcome.isSuccess, isFalse);
      expect(outcome.message, 'Agrega al menos un producto.');
      expect(outcome.isWarning, isTrue);

      vm.dispose();
    });

    test('exige cliente cuando la venta queda fiada', () async {
      final vm = _demoViewModel();
      await vm.load();
      vm.addProduct(vm.products.first);

      final missing = await vm.checkout(receivedText: '1');
      expect(missing.isSuccess, isFalse);
      expect(missing.message, contains('Selecciona un cliente'));

      vm.setCustomer(vm.customers.first.id);
      final outcome = await vm.checkout(receivedText: '1');

      expect(outcome.isSuccess, isTrue);
      expect(outcome.value!.creditAmount, greaterThan(0));
      expect(vm.customerId, isNull);

      vm.dispose();
    });

    test('expone los permisos de venta fuera de demo', () {
      final vm = PosSaleViewModel(
        repository: CommerceRepository(api: ApiClient(), token: null),
        isDemo: false,
        permissions: const {'sales.create'},
      );

      expect(vm.canSell, isTrue);

      vm.dispose();
    });
  });
}
